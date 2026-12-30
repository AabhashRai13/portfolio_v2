/** How far Flutter lets a mouse move before a press becomes a pull. */
const mouseSlop = 2;

/** Leaves a press on the phone to Flutter, whatever the browser would make of it. */
export function handPressesOver(box: Element): void {
  let press: PointerEvent | undefined;
  // Out of its outline too, where the page takes the pointer.
  box.addEventListener('pointerdown', (event) => {
    press = event as PointerEvent;
    (press.target as Element).setPointerCapture(press.pointerId);
  });
  // The click that ends a pull would give a tile the focus. Flutter listens on
  // the document, so this has to come before it.
  addEventListener(
    'click',
    (event) => {
      // A screen reader's click belongs to no pointer.
      const endsPress = (event as PointerEvent).pointerId === press?.pointerId;
      if (!press || !endsPress || press.pointerType !== 'mouse' || !box.contains(event.target as Node)) return;
      const pulled = Math.hypot(event.clientX - press.clientX, event.clientY - press.clientY);
      if (pulled <= mouseSlop) return;
      event.preventDefault();
      event.stopPropagation();
    },
    true,
  );
  // The tiles are links, and the browser would drag the link instead.
  box.addEventListener('dragstart', (event) => event.preventDefault());
  // Flutter gives the first tile any focus that comes without a target.
  box.addEventListener('mousedown', (event) => {
    if (!(event.target as Element).closest('input, textarea')) event.preventDefault();
  });
}
