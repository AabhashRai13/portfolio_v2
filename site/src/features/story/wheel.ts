import type { Journey } from './journey';
import type { Places } from './places';
import { watchPushes } from './pushes';
import { isForStage, type Visitor } from './visitor';

const pixelsPerLine = 32;

function pixelsOf({ deltaY, deltaMode }: WheelEvent): number {
  if (deltaMode === WheelEvent.DOM_DELTA_LINE) return deltaY * pixelsPerLine;
  return deltaMode === WheelEvent.DOM_DELTA_PAGE ? deltaY * innerHeight : deltaY;
}

const isSideways = ({ deltaX, deltaY }: WheelEvent) => Math.abs(deltaX) > Math.abs(deltaY);

/** One push of a wheel or trackpad is one step. Returns how to enter the stage from below. */
export function followWheel(journey: Journey, places: Places, visitor: Visitor): (isUnderWay: boolean) => void {
  const isPush = watchPushes();
  /** What is left of a push that was for the stage does not move the page below it. */
  let isPushOfStage = false;

  /** A browser that already scrolls does not stop for a script, so the page is held until it does. */
  function holdPage(): void {
    const root = document.documentElement;
    const letGo = () => {
      if (journey.isGliding() || visitor.isTurningWheel()) setTimeout(letGo, 45);
      else root.classList.remove('held');
    };
    root.classList.add('held');
    letGo();
  }

  function enterFromBelow(isUnderWay: boolean): void {
    isPushOfStage = true;
    journey.comeBack();
    if (isUnderWay) holdPage();
  }

  function onWheel(event: WheelEvent): void {
    if (event.ctrlKey || isSideways(event) || !isForStage(event)) return;
    const turn = pixelsOf(event);
    const hasPushed = isPush(turn, event.timeStamp);
    visitor.turnsWheel();
    const isOnStage = !places.isBelow() || journey.isGliding();
    if (hasPushed) isPushOfStage = isOnStage;
    const isEntering = !isOnStage && !isPushOfStage && turn < 0 && scrollY + turn < places.endOfStory();
    if (!isOnStage && !isPushOfStage && !isEntering) return;
    if (event.cancelable) event.preventDefault();
    if (isEntering) enterFromBelow(!event.cancelable);
    else if (hasPushed) journey.move(Math.sign(turn));
  }

  addEventListener('wheel', onWheel, { passive: false });
  return enterFromBelow;
}
