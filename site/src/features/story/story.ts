import { iconClicked, prepareScreens, shrinkOntoIcons } from './icons';
import { journeyThrough, type Journey } from './journey';
import { followKeys } from './keys';
import { placesIn, type Places } from './places';
import { followScrolling } from './scrolling';
import { openStage, type Stage } from './stage';
import { followSwipes } from './swipes';
import { watchVisitor } from './visitor';
import { followWheel } from './wheel';

/**
 * While a page loads, the browser makes its own jumps to the address, and lands beside
 * the step. Whoever has moved on by then stays where they are.
 */
function goAgainOnceLoaded(goToAddress: () => void): void {
  const waiting = new AbortController();
  const { signal } = waiting;
  addEventListener('load', goToAddress, { signal });
  for (const hand of ['wheel', 'pointerdown', 'keydown']) {
    addEventListener(hand, () => waiting.abort(), { signal, passive: true });
  }
}

function followLinks(story: HTMLElement, stage: Stage, journey: Journey): void {
  const goToAddress = () => {
    const named = stage.stepNamed(location.hash);
    if (named >= 0) journey.goTo(named);
  };
  goToAddress();
  addEventListener('hashchange', goToAddress);
  goAgainOnceLoaded(goToAddress);
  story.addEventListener('click', (click) => {
    const hash = iconClicked(click);
    if (!hash) return;
    click.preventDefault();
    journey.goTo(stage.stepNamed(hash));
  });
}

function followFocus(stage: Stage, journey: Journey, places: Places): void {
  stage.steps.forEach((step, index) =>
    step.addEventListener('focusin', () => {
      if (index !== stage.current() || places.isBelow()) journey.goTo(index);
    }),
  );
}

function followHands(stage: Stage, journey: Journey, places: Places): void {
  const visitor = watchVisitor();
  const enterFromBelow = followWheel(journey, places, visitor);
  followScrolling(stage, journey, places, visitor, enterFromBelow);
  followKeys(journey, places);
  followSwipes(stage.element, journey, visitor);
}

/**
 * Tells a story on a stage that stays put. One push of a wheel, a trackpad, a finger
 * or a key moves one step, however hard it is, and the step plays on its own clock.
 * The page still has its length, so the scroll bar works too: while the stage is
 * pinned, nobody sees the page jump to where a step belongs.
 */
export function startStory(story: HTMLElement): void {
  const isCalm = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const stage = openStage(story, isCalm);
  const places = placesIn(story, stage.lastStep);
  const journey = journeyThrough(stage, places);
  const showNearest = () => stage.show(places.nearestStep());

  shrinkOntoIcons(story);
  showNearest();
  followLinks(story, stage, journey);
  followFocus(stage, journey, places);
  addEventListener('resize', () => {
    shrinkOntoIcons(story);
    journey.stayInPlace();
  });
  prepareScreens(story);

  if (isCalm) addEventListener('scroll', showNearest, { passive: true });
  else followHands(stage, journey, places);
}
