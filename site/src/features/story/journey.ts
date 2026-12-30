import { jump, pageGlider } from './glide';
import type { Places } from './places';
import type { Stage } from './stage';

/** How long a step has the stage before a key that is held down moves on. */
const timeOfStep = 850;

export type Journey = ReturnType<typeof journeyThrough>;

/** Moves a visitor from step to step, and between the stage and what lies below it. */
export function journeyThrough(stage: Stage, places: Places) {
  const glider = pageGlider();
  let steppedAt = -Infinity;
  let isLeaving = false;
  let wasBelow = places.isBelow();
  let endBefore = places.endOfStory();

  function goTo(step: number): void {
    if (step !== stage.current()) steppedAt = performance.now();
    wasBelow = isLeaving = false;
    glider.stop();
    jump(places.placeOf(step));
    stage.show(step);
  }

  function leave(): void {
    isLeaving = true;
    glider.glideTo(places.endOfStory());
  }

  function comeBack(): void {
    isLeaving = false;
    stage.show(stage.lastStep);
    glider.glideTo(places.endOfStage());
  }

  function turnRound(way: number): void {
    if (way > 0 === isLeaving) return;
    if (isLeaving) comeBack();
    else leave();
  }

  function move(way: number): void {
    const next = stage.current() + way;
    if (glider.isGliding()) turnRound(way);
    else if (next > stage.lastStep) leave();
    else if (next >= 0) goTo(next);
  }

  /** Whether the page has just come up from below the story. */
  function hasComeUp(): boolean {
    const isComingUp = wasBelow && !places.isBelow();
    wasBelow = places.isBelow();
    return isComingUp;
  }

  function settle(): void {
    if (glider.isGliding() || places.isBelow() || places.isPinned()) return;
    const isNearStage = scrollY - places.endOfStage() < innerHeight / 2;
    glider.glideTo(isNearStage ? places.endOfStage() : places.endOfStory());
  }

  /** A phone hides its address bar while it scrolls, so the size can change before the scroll is told. */
  function stayInPlace(): void {
    wasBelow ||= scrollY >= endBefore - 1;
    endBefore = places.endOfStory();
    const place = wasBelow ? Math.max(scrollY, places.endOfStory()) : places.placeOf(stage.current());
    if (scrollY !== place) jump(place);
  }

  return {
    goTo,
    comeBack,
    move,
    settle,
    hasComeUp,
    stayInPlace,
    isGliding: glider.isGliding,
    hasJustStepped: () => performance.now() - steppedAt < timeOfStep,
  };
}
