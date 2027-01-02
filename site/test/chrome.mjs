import { spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const installed = [
  process.env.CHROME,
  '/usr/bin/google-chrome',
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
].find((file) => file && fs.existsSync(file));

/**
 * Chrome without a way out. Every request goes to `answer({ url, method, body,
 * headers })`, and one it does not answer fails.
 */
export async function openChrome(answer) {
  if (!installed) throw new Error('Name a Chrome to test with in CHROME.');
  const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'site-test-'));
  const chrome = spawn(
    installed,
    [
      '--headless=new',
      '--remote-debugging-port=0',
      `--user-data-dir=${profile}`,
      '--no-first-run',
      '--disable-background-networking',
      '--disable-features=BackForwardCache',
      '--disable-web-security',
      '--host-resolver-rules=MAP * ~NOTFOUND',
      'about:blank',
    ],
    { stdio: ['ignore', 'ignore', 'pipe'] },
  );
  const { send, listen, disconnect } = await connect(await addressOf(chrome));

  /** A `mobile` page has its scrollbar over it, as on a phone. On a desktop it can take its width from the page. */
  async function openPage({ width = 1440, height = 900, mobile = false } = {}) {
    const { targetId } = await send('Target.createTarget', { url: 'about:blank' });
    const { sessionId } = await send('Target.attachToTarget', { targetId, flatten: true });
    const command = (method, params) => send(method, params, sessionId);
    listen(sessionId, 'Fetch.requestPaused', async ({ requestId, request }) => {
      const reply = await answer({ ...request, body: request.postData });
      if (!reply) return command('Fetch.failRequest', { requestId, errorReason: 'NameNotResolved' });
      const { status = 200, type = 'application/json', body } = reply;
      return command('Fetch.fulfillRequest', {
        requestId,
        responseCode: status,
        responseHeaders: [{ name: 'Content-Type', value: type }],
        body: Buffer.from(body).toString('base64'),
      });
    });
    await command('Page.enable');
    await command('Fetch.enable', {});
    const resize = (size) =>
      command('Emulation.setDeviceMetricsOverride', { height, deviceScaleFactor: 1, mobile, ...size });
    await resize({ width });

    async function run(expression) {
      const { result, exceptionDetails } = await command('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
      if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text);
      return result.value;
    }
    async function until(expression) {
      const end = Date.now() + 10_000;
      for (;;) {
        const value = await run(expression).catch(() => undefined);
        if (value) return value;
        if (Date.now() > end) throw new Error(`This never came true: ${expression}`);
        await new Promise((resume) => setTimeout(resume, 50));
      }
    }
    async function open(url) {
      await command('Page.navigate', { url });
      await until(`location.href === ${JSON.stringify(url)} && document.readyState === 'complete'`);
    }
    return { command, open, run, until, resize, close: () => send('Target.closeTarget', { targetId }) };
  }

  async function close() {
    disconnect();
    const gone = new Promise((resolve) => chrome.once('exit', resolve));
    chrome.kill();
    await gone;
    // On a Mac the updater that Chrome starts would keep this open for minutes.
    chrome.stderr.destroy();
    fs.rmSync(profile, { recursive: true, force: true, maxRetries: 5 });
  }
  return { openPage, close };
}

const addressOf = (chrome) =>
  new Promise((resolve, reject) => {
    let said = '';
    chrome.stderr.on('data', (data) => {
      said += data;
      const address = said.match(/ws:\/\/\S+/);
      if (address) resolve(address[0]);
    });
    chrome.on('exit', () => reject(new Error(said)));
  });

async function connect(address) {
  const socket = new WebSocket(address);
  await new Promise((resolve) => socket.addEventListener('open', resolve, { once: true }));
  const waiting = new Map();
  const listeners = new Map();
  let last = 0;
  const send = (method, params = {}, sessionId) =>
    new Promise((resolve, reject) => {
      waiting.set(++last, { resolve, reject });
      socket.send(JSON.stringify({ id: last, method, params, sessionId }));
    });
  socket.addEventListener('message', ({ data }) => {
    const { id, result, error, sessionId, method, params } = JSON.parse(data);
    if (!id) return void listeners.get(`${sessionId} ${method}`)?.(params)?.catch(() => {});
    const { resolve, reject } = waiting.get(id);
    waiting.delete(id);
    if (error) reject(new Error(error.message));
    else resolve(result);
  });
  const listen = (sessionId, method, listener) => listeners.set(`${sessionId} ${method}`, listener);
  return { send, listen, disconnect: () => socket.close() };
}
