// What a Mac sends for a push, as [turn, milliseconds since the last one]. A tidy curve
// hides most mistakes, so these are as uneven as the real ones, and the same every run.

export function dice(seed) {
  let state = seed >>> 0;
  return () => ((state = (state * 1664525 + 1013904223) >>> 0) / 2 ** 32);
}
const between = (roll, low, high) => low + roll() * (high - low);

/** Fingers on the pad, a bump as they lift, and a tail. Dropped frames make some turns double. */
export function swipe(roll, { peak = between(roll, 6, 160), way = 1 } = {}) {
  const frame = roll() < 0.5 ? 1000 / 60 : 1000 / 120;
  const press = between(roll, 60, 450);
  const summit = between(roll, 0.4, 0.95);
  const lift = between(roll, 0, 40);
  const afterLift = peak * between(roll, 0.7, 1.2);
  const fading = between(roll, 180, 480);
  const strengthAt = (time) => {
    if (time > press) return afterLift * Math.exp((press - time) / fading) * between(roll, 0.88, 1.12);
    const part = time / press;
    const rising = Math.sin(((part / summit) * Math.PI) / 2) ** 1.5;
    const falling = 1 - (0.35 * (part - summit)) / (1 - summit);
    return peak * (part < summit ? rising : falling) * between(roll, 0.75, 1.25);
  };
  const events = [];
  let distance = 0;
  let gap = 0;
  let hasLifted = false;
  for (let time = 0; time < press || strengthAt(time) > 0.6; time += frame) {
    distance += (strengthAt(time) * frame * 60) / 1000;
    gap += frame;
    if (time > press && !hasLifted) {
      gap += lift;
      hasLifted = true;
    }
    if (roll() < 0.12 || Math.round(distance) < 1) continue;
    events.push([way * Math.round(distance), gap]);
    distance -= Math.round(distance);
    gap = 0;
  }
  return events;
}

/** Fingers that land on the pad stop what is left of the swipe before. */
export function swipesAfterEachOther(roll, { soonest, latest, way = 1 }) {
  let time = 0;
  const until = between(roll, soonest, latest);
  const first = swipe(roll).filter(([, gap]) => (time += gap) < until);
  const [[turn], ...others] = swipe(roll, { way });
  return [...first, [turn, between(roll, 60, 120)], ...others];
}

export const slowDrag = (roll) =>
  Array.from({ length: between(roll, 50, 130) }, () => [Math.max(1, Math.round(between(roll, 2, 14))), 1000 / 60]);

export const restingFingers = (roll) => Array.from({ length: between(roll, 1, 3) }, () => [1, between(roll, 8, 30)]);
