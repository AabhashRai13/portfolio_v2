/** Moves a mouse, a finger or keys the way a visitor would, on a page of test/chrome.mjs. */
export function handsOn({ command, run }) {
  const keys = { Tab: 9, Enter: 13, ' ': 32, ArrowLeft: 37, ArrowRight: 39 };
  const written = { Enter: '\r', ' ': ' ' };
  const mouse = (type, { x, y }, more = {}) =>
    command('Input.dispatchMouseEvent', { type, x, y, button: 'left', buttons: type === 'mouseReleased' ? 0 : 1, clickCount: 1, ...more });
  const touch = (type, ...touchPoints) => command('Input.dispatchTouchEvent', { type, touchPoints });
  const path = ({ x, y }, distance) => [0.25, 0.5, 0.75, 1].map((part) => ({ x: x + distance * part, y }));

  return {
    centreOf: (selector) =>
      run(`(({ x, y, width, height }) => ({ x: x + width / 2, y: y + height / 2 }))(document.querySelector('${selector}').getBoundingClientRect())`),
    async press(key, modifiers = 0) {
      const event = { key, code: key === ' ' ? 'Space' : key, windowsVirtualKeyCode: keys[key], modifiers };
      await command('Input.dispatchKeyEvent', { type: 'keyDown', text: written[key], ...event });
      await command('Input.dispatchKeyEvent', { type: 'keyUp', ...event });
    },
    async click(at) {
      await mouse('mousePressed', at);
      await mouse('mouseReleased', at);
    },
    async drag(from, distance) {
      await mouse('mousePressed', from);
      for (const at of path(from, distance)) await mouse('mouseMoved', at);
      await mouse('mouseReleased', path(from, distance).at(-1));
    },
    async swipe(from, distance) {
      await touch('touchStart', from);
      for (const at of path(from, distance)) await touch('touchMove', at);
      await touch('touchEnd');
    },
    hold: (at) => touch('touchStart', at),
    scroll: (at, deltaX, deltaY = 0) =>
      command('Input.dispatchMouseEvent', { type: 'mouseWheel', ...at, deltaX, deltaY }),
  };
}
