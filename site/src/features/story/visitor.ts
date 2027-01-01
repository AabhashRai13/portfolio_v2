/** A flick from below is over when nothing came for this long. */
const quiet = 90;
const longestTurn = 200;
/** How long the page may go on moving after a finger has left it. */
const longestCoast = 2500;

export type Visitor = ReturnType<typeof watchVisitor>;

/** Remembers when a visitor last moved the page by hand. */
export function watchVisitor() {
  let turnedAt = -Infinity;
  let touchedAt = -Infinity;
  const since = (moment: number) => performance.now() - moment;

  return {
    turnsWheel: () => (turnedAt = performance.now()),
    touches: () => (touchedAt = performance.now()),
    isTurningWheel: () => since(turnedAt) < quiet,
    isMovingPage: () => since(turnedAt) < longestTurn || since(touchedAt) < longestCoast,
  };
}

export const isZoomedIn = () => (visualViewport?.scale ?? 1) > 1.01;

/** Zoomed in, a visitor moves around the page, and an open menu scrolls by itself. */
export const isForStage = ({ target }: Event) => !isZoomedIn() && !(target as Element).closest('.menu[open] nav');
