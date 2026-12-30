import fs from 'node:fs';
import path from 'node:path';

const root = new URL('../dist/', import.meta.url).pathname;
const types = { '.html': 'text/html', '.css': 'text/css', '.js': 'text/javascript', '.webp': 'image/webp', '.woff2': 'font/woff2' };

/** What the live server would answer from the finished build. */
export function builtFile(pathname) {
  const file = path.join(root, path.extname(pathname) ? pathname : `${pathname === '/' ? '/index' : pathname}.html`);
  if (!fs.existsSync(file)) return { status: 404, type: 'text/plain', body: '' };
  return { type: types[path.extname(file)], body: fs.readFileSync(file) };
}
