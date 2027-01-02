/** Moves a mouse, a finger or keys the way a visitor would, on a page of test/chrome.mjs. */
export function handsOn({ command, run }) {
  const keys = { Tab: 9, Enter: 13, Escape: 27, ' ': 32, PageDown: 34, ArrowLeft: 37, ArrowUp: 38, ArrowRight: 39, ArrowDown: 40, PageUp: 33, Home: 36 };
  const shift = { key: 'Shift', code: 'ShiftLeft', windowsVirtualKeyCode: 16 };
  const withShift = 8;
  const written = { Enter: '\r', ' ': ' ' };
  const mouse = (type, { x, y }, more = {}) =>
    command('Input.dispatchMouseEvent', { type, x, y, button: 'left', buttons: type === 'mouseReleased' ? 0 : 1, clickCount: 1, ...more });
  const touch = (type, ...touchPoints) => command('Input.dispatchTouchEvent', { type, touchPoints });
  const path = ({ x, y }, across, down) => Array.from({ length: 20 }, (_, step) => (step + 1) / 20).map((part) => ({ x: x + across * part, y: y + down * part }));

  const letGo = (at) => mouse('mouseReleased', at);

  /** Leaves the button down. */
  async function pull(from, across, down = 0) {
    await mouse('mousePressed', from);
    for (const at of path(from, across, down)) await mouse('mouseMoved', at);
  }

  /** Leaves the finger down. */
  async function pullByFinger(from, across, down = 0) {
    await touch('touchStart', from);
    for (const at of path(from, across, down)) await touch('touchMove', at);
  }
  const liftFinger = () => touch('touchEnd');

  async function press(key, modifiers = 0) {
    const event = { key, code: key === ' ' ? 'Space' : key, windowsVirtualKeyCode: keys[key], modifiers };
    await command('Input.dispatchKeyEvent', { type: written[key] ? 'keyDown' : 'rawKeyDown', text: written[key], ...event });
    await command('Input.dispatchKeyEvent', { type: 'keyUp', ...event });
  }

  return {
    pull,
    letGo,
    centreOf: (selector) =>
      run(`(({ x, y, width, height }) => ({ x: x + width / 2, y: y + height / 2 }))(document.querySelector('${selector}').getBoundingClientRect())`),
    press,
    /** Flutter takes it for a plain Tab unless Shift itself goes down. */
    async pressShiftTab() {
      await command('Input.dispatchKeyEvent', { type: 'rawKeyDown', ...shift, modifiers: withShift });
      await press('Tab', withShift);
      await command('Input.dispatchKeyEvent', { type: 'keyUp', ...shift });
    },
    point: (at) => mouse('mouseMoved', at, { button: 'none', buttons: 0 }),
    async click(at) {
      await mouse('mousePressed', at);
      await letGo(at);
    },
    async drag(from, across, down = 0) {
      await pull(from, across, down);
      await letGo({ x: from.x + across, y: from.y + down });
    },
    pullByFinger,
    liftFinger,
    async swipe(from, across, down = 0) {
      await pullByFinger(from, across, down);
      await liftFinger();
    },
    hold: (at) => touch('touchStart', at),
    scroll: (at, deltaX, deltaY = 0) =>
      command('Input.dispatchMouseEvent', { type: 'mouseWheel', ...at, deltaX, deltaY }),
  };
}
