import { jump, pageGlider } from './glide';
import { watchPushes } from './pushes';
import { hang } from './swing';

/** How long a step has the stage before a push that is held down moves on. */
const timeOfStep = 850;
const reachOfSwipe = 32;
/** How long the page may go on moving after a finger has left it. */
const longestCoast = 2500;
const pixelsPerLine = 32;
const keys: Record<string, number> = { ArrowDown: 1, PageDown: 1, ArrowUp: -1, PageUp: -1 };

function pixelsOf({ deltaY, deltaMode }: WheelEvent): number {
  if (deltaMode === WheelEvent.DOM_DELTA_LINE) return deltaY * pixelsPerLine;
  return deltaMode === WheelEvent.DOM_DELTA_PAGE ? deltaY * innerHeight : deltaY;
}

/** Closed apps wait where their icons are, at the size of an icon. */
function shrinkOntoIcons(story: HTMLElement): void {
  for (const app of story.querySelectorAll<HTMLElement>('.app')) {
    const icon = story.querySelector<HTMLElement>(`[href="#${app.dataset.app}"] img`)!;
    app.style.setProperty('--small', `${icon.offsetWidth / app.offsetWidth}`);
    app.style.setProperty('--x', `${icon.offsetLeft + (icon.offsetWidth - app.offsetWidth) / 2}px`);
    app.style.setProperty('--y', `${icon.offsetTop + (icon.offsetHeight - app.offsetHeight) / 2}px`);
  }
}

/**
 * Tells a story on a stage that stays put. One push of a wheel, a trackpad, a finger
 * or a key moves one step, however hard it is, and the step plays on its own clock.
 * The page still has its length, so the scroll bar works too: while the stage is
 * pinned, nobody sees the page jump to where a step belongs.
 */
export function startStory(story: HTMLElement): void {
  const stage = story.querySelector<HTMLElement>('.stage')!;
  const steps = [...story.querySelectorAll<HTMLElement>('.step')];
  const pictures = [...story.querySelectorAll<HTMLElement>('[data-step]')];
  const lastStep = steps.length - 1;
  const phone = hang(story.querySelector('.swinging')!);
  const isCalm = matchMedia('(prefers-reduced-motion: reduce)').matches;
  let step = -1;

  const endOfStage = () => story.offsetTop + story.offsetHeight - innerHeight;
  const endOfStory = () => Math.min(story.offsetTop + story.offsetHeight, document.documentElement.scrollHeight - innerHeight);
  const placeOf = (one: number) => story.offsetTop + (one * (endOfStage() - story.offsetTop)) / lastStep;
  const isBelow = () => scrollY >= endOfStory() - 1;
  const nearestStep = () => {
    const nearest = Math.round(((scrollY - story.offsetTop) / (endOfStage() - story.offsetTop)) * lastStep);
    return Math.min(lastStep, Math.max(0, nearest));
  };

  function show(next: number): void {
    if (next === step) return;
    const way = step < 0 ? 0 : Math.sign(next - step);
    story.classList.toggle('switching', step > 0 && next > 0);
    story.classList.toggle('begun', next > 0);
    step = next;
    steps.forEach((one, index) => one.classList.toggle('on', index === next));
    for (const picture of pictures) {
      const own = Number(picture.dataset.step);
      picture.classList.toggle('on', next === own || (next === 0 && 'opens' in picture.dataset));
      picture.classList.toggle('playing', next === own);
    }
    stage.style.setProperty('--ink', steps[next].style.getPropertyValue('--ink'));
    if (isCalm) return;
    phone.restAt(next === 0 ? -5 : 0);
    phone.push(way);
  }

  let busyUntil = 0;
  let waiting: ReturnType<typeof setTimeout> | undefined;
  const isBusy = () => performance.now() < busyUntil;

  function goTo(next: number): void {
    clearTimeout(waiting);
    wasBelow = false;
    jump(placeOf(next));
    if (next !== step) busyUntil = performance.now() + timeOfStep;
    show(next);
  }

  let wasBelow = isBelow();
  let lastTurn = -Infinity;
  let lastTouch = -Infinity;
  const isMovedByHand = () => performance.now() - lastTurn < 200 || performance.now() - lastTouch < longestCoast;
  const isZoomedIn = () => (visualViewport?.scale ?? 1) > 1.01;
  /** Zoomed in, a visitor moves around the page, and an open menu scrolls by itself. */
  const isForThePage = ({ target }: Event) => !isZoomedIn() && !(target as Element).closest('.menu[open] nav');
  /** From a push until the next one, the rest of its flick is not for the page. */
  let isDyingOut = false;
  const glider = pageGlider(() => !isDyingOut || performance.now() - lastTurn > 90);

  function enterFromBelow(): void {
    clearTimeout(waiting);
    busyUntil = performance.now() + timeOfStep;
    show(lastStep);
    glider.glideTo(endOfStage());
  }

  /** A push during a step is kept for when that step is over. */
  function move(way: number): void {
    clearTimeout(waiting);
    if (glider.isGliding()) return;
    if (isBusy()) return void (waiting = setTimeout(move, busyUntil - performance.now() + 5, way));
    if (step + way > lastStep) glider.glideTo(endOfStory());
    else if (step + way >= 0) goTo(step + way);
  }

  const readPush = watchPushes();
  function onWheel(event: WheelEvent): void {
    const isSideways = Math.abs(event.deltaX) > Math.abs(event.deltaY);
    if (event.ctrlKey || isSideways || !isForThePage(event)) return;
    const turn = pixelsOf(event);
    lastTurn = performance.now();
    const push = readPush(turn, lastTurn);
    if (push === 'new' || (push && isBelow() && !glider.isGliding())) isDyingOut = false;
    const isEntering = isBelow() && turn < 0 && scrollY + turn < endOfStory();
    if (isBelow() && !isEntering && !isDyingOut && !glider.isGliding()) return;
    if (event.cancelable) event.preventDefault();
    const isStillTheLast = push === 'held' && isBusy();
    if (!push || isStillTheLast || glider.isGliding()) return;
    isDyingOut = true;
    if (isEntering) enterFromBelow();
    else if (!isBelow()) move(Math.sign(turn));
  }

  function onKey(event: KeyboardEvent): void {
    if (event.altKey || event.ctrlKey || event.metaKey || isBelow()) return;
    const isSpace = event.key === ' ' && !(event.target as Element).closest('button, a, summary');
    const way = isSpace ? (event.shiftKey ? -1 : 1) : keys[event.key];
    if (!way) return;
    event.preventDefault();
    move(way);
  }

  let start: number | undefined;
  function onTouchStart(event: TouchEvent): void {
    const isSwipe = event.touches.length === 1 && isForThePage(event);
    start = isSwipe ? event.touches[0].clientY : undefined;
  }
  function onTouchMove({ touches }: TouchEvent): void {
    if (start === undefined || Math.abs(start - touches[0].clientY) < reachOfSwipe) return;
    move(Math.sign(start - touches[0].clientY));
    start = undefined;
  }

  let settling: ReturnType<typeof setTimeout> | undefined;
  /** For what else scrolls: the scroll bar, the Home key, a finger from below. */
  function onScroll(): void {
    const isEntering = wasBelow && !isBelow();
    wasBelow = isBelow();
    if (glider.isGliding() || wasBelow) return;
    if (isEntering && isMovedByHand()) return enterFromBelow();
    if (scrollY <= endOfStage() + 1) show(nearestStep());
    clearTimeout(settling);
    settling = setTimeout(leaveNothingHalfWay, 160);
  }
  function leaveNothingHalfWay(): void {
    if (glider.isGliding() || isBelow() || scrollY <= endOfStage() + 1) return;
    glider.glideTo(scrollY - endOfStage() < innerHeight / 2 ? endOfStage() : endOfStory());
  }

  function onResize(): void {
    shrinkOntoIcons(story);
    const place = wasBelow ? Math.max(scrollY, endOfStory()) : placeOf(step);
    if (scrollY !== place) jump(place);
  }

  function goToAddress(): void {
    const named = steps.findIndex(({ id }) => id && `#${id}` === location.hash);
    if (named >= 0) goTo(named);
  }

  function onClick(click: MouseEvent): void {
    const icon = (click.target as Element).closest<HTMLAnchorElement>('.home a[href^="#"]');
    if (!icon) return;
    click.preventDefault();
    goTo(steps.findIndex(({ id }) => `#${id}` === icon.hash));
  }

  shrinkOntoIcons(story);
  show(nearestStep());
  goToAddress();
  addEventListener('hashchange', goToAddress);
  addEventListener('resize', onResize);
  story.addEventListener('click', onClick);
  steps.forEach((one, index) => one.addEventListener('focusin', () => (index !== step || isBelow()) && goTo(index)));
  // Decoded before it opens, or the first opening would wait for it.
  for (const screen of story.querySelectorAll<HTMLImageElement>('.app img')) screen.decode().catch(() => {});

  if (isCalm) return addEventListener('scroll', () => show(nearestStep()), { passive: true });
  addEventListener('scroll', onScroll, { passive: true });
  addEventListener('wheel', onWheel, { passive: false });
  addEventListener('keydown', onKey);
  addEventListener('touchmove', () => (lastTouch = performance.now()), { passive: true });
  visualViewport?.addEventListener('resize', () => stage.classList.toggle('by-push', !isZoomedIn()));
  stage.classList.add('by-push');
  stage.addEventListener('touchstart', onTouchStart, { passive: true });
  stage.addEventListener('touchmove', onTouchMove, { passive: true });
}
