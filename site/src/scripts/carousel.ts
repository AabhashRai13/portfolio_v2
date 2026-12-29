const turnEvery = 5000;
const swipeDistance = 40;
const quietAfterScroll = 200;

/**
 * Gathers the posters round the middle one, and lets a visitor turn them. A
 * sideways drag or scroll turns one step, and so does an arrow key, which takes
 * the focus along. A click opens the middle poster and fetches one at the side.
 */
export function startCarousel(root: HTMLElement): void {
  const stage = root.querySelector<HTMLElement>('.stage')!;
  const list = stage.querySelector('ul')!;
  const slides = [...list.children] as HTMLElement[];
  const links = slides.map((slide) => slide.querySelector('a')!);
  const pills = root.querySelector<HTMLElement>('.pills')!;
  const calm = matchMedia('(prefers-reduced-motion: reduce)');
  let middle = 0;
  let isHeld = false;
  let clock: number | undefined;

  const show = (next: number) => {
    const wasOnPoster = list.contains(document.activeElement);
    middle = (next + slides.length) % slides.length;
    slides.forEach((slide, index) => {
      const steps = (index - middle + slides.length) % slides.length;
      slide.dataset.place = steps === 0 ? 'middle' : steps === 1 ? 'right' : 'left';
      slide.ariaHidden = steps === 0 ? null : 'true';
      links[index].tabIndex = steps === 0 ? 0 : -1;
    });
    [...pills.children].forEach((pill, index) => (pill.ariaCurrent = index === middle ? 'true' : null));
    if (wasOnPoster) links[middle].focus({ preventScroll: true });
  };

  const isBusy = () => isHeld || root.matches(':hover, :focus-within') || calm.matches || document.hidden;
  const restartClock = () => {
    clearInterval(clock);
    clock = window.setInterval(() => isBusy() || show(middle + 1), turnEvery);
  };
  const turnTo = (next: number) => {
    show(next);
    restartClock();
  };

  [...pills.children].forEach((pill, index) => pill.addEventListener('click', () => turnTo(index)));
  for (const [name, step] of [['previous', -1], ['next', 1]] as const) {
    const arrow = stage.querySelector<HTMLButtonElement>(`.${name}`)!;
    arrow.hidden = false;
    arrow.addEventListener('click', () => turnTo(middle + step));
  }
  root.addEventListener('keydown', ({ key, altKey, ctrlKey, metaKey, shiftKey }) => {
    if (altKey || ctrlKey || metaKey || shiftKey) return;
    if (key === 'ArrowLeft') turnTo(middle - 1);
    if (key === 'ArrowRight') turnTo(middle + 1);
  });
  const endsSwipe = turnBySwipe();
  slides.forEach((slide, index) =>
    slide.addEventListener('click', (click) => {
      if (index === middle && !endsSwipe(click)) return;
      click.preventDefault();
      if (!endsSwipe(click)) turnTo(index);
    }),
  );
  turnByScroll();

  /** Returns how to tell a click that only ends a swipe. One from the keyboard has no detail. */
  function turnBySwipe(): (click: MouseEvent) => boolean {
    let from = 0;
    let hasSwiped = false;
    stage.addEventListener('pointerdown', ({ clientX }) => {
      from = clientX;
      isHeld = true;
      hasSwiped = false;
    });
    addEventListener('pointerup', ({ clientX }) => {
      if (!isHeld) return;
      isHeld = false;
      const moved = clientX - from;
      hasSwiped = Math.abs(moved) >= swipeDistance;
      if (hasSwiped) turnTo(middle - Math.sign(moved));
    });
    addEventListener('pointercancel', () => (isHeld = false));
    return ({ detail }) => hasSwiped && detail > 0;
  }

  /** One swipe on a trackpad is many small scrolls, which go on after the fingers have left. */
  function turnByScroll(): void {
    let scrolled = 0;
    let hasTurned = false;
    let quiet: number | undefined;
    stage.addEventListener('wheel', (scroll) => {
      if (Math.abs(scroll.deltaX) <= Math.abs(scroll.deltaY)) return;
      scroll.preventDefault();
      clearTimeout(quiet);
      quiet = window.setTimeout(() => {
        scrolled = 0;
        hasTurned = false;
      }, quietAfterScroll);
      scrolled += scroll.deltaX;
      if (hasTurned || Math.abs(scrolled) < swipeDistance) return;
      hasTurned = true;
      turnTo(middle + Math.sign(scrolled));
    });
  }

  pills.hidden = false;
  stage.classList.add('turning');
  turnTo(0);
}
