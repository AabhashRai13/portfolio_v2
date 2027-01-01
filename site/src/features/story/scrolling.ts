import type { Journey } from './journey';
import type { Places } from './places';
import type { Stage } from './stage';
import type { Visitor } from './visitor';

const timeToSettle = 160;

/** For what else scrolls: the scroll bar, the Home key, a finger from below. */
export function followScrolling(
  stage: Stage,
  journey: Journey,
  places: Places,
  visitor: Visitor,
  enterFromBelow: (isUnderWay: boolean) => void,
): void {
  let settling: ReturnType<typeof setTimeout> | undefined;

  function onScroll(): void {
    const isEntering = journey.hasComeUp();
    if (journey.isGliding() || places.isBelow()) return;
    if (isEntering && visitor.isMovingPage()) return enterFromBelow(true);
    if (places.isPinned()) stage.show(places.nearestStep());
    clearTimeout(settling);
    settling = setTimeout(journey.settle, timeToSettle);
  }

  addEventListener('scroll', onScroll, { passive: true });
}
