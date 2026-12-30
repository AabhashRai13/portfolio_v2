import type { Journey } from './journey';
import { isForStage, isZoomedIn, type Visitor } from './visitor';

const reachOfSwipe = 32;

/** One swipe over the stage is one step. */
export function followSwipes(stage: HTMLElement, journey: Journey, visitor: Visitor): void {
  let start: number | undefined;

  function onTouchStart(event: TouchEvent): void {
    const isSwipe = event.touches.length === 1 && isForStage(event);
    start = isSwipe ? event.touches[0].clientY : undefined;
  }

  function onTouchMove({ touches }: TouchEvent): void {
    if (start === undefined) return;
    const reach = start - touches[0].clientY;
    if (Math.abs(reach) < reachOfSwipe) return;
    journey.move(Math.sign(reach));
    start = undefined;
  }

  const takeSwipes = () => stage.classList.toggle('by-push', !isZoomedIn());

  addEventListener('touchmove', visitor.touches, { passive: true });
  visualViewport?.addEventListener('resize', takeSwipes);
  stage.classList.add('by-push');
  stage.addEventListener('touchstart', onTouchStart, { passive: true });
  stage.addEventListener('touchmove', onTouchMove, { passive: true });
}
