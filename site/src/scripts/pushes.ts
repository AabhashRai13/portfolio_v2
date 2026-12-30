export type Push = 'new' | 'held' | undefined;

const rest = 140;
const memory = 12;
const softest = 4;

const average = (sizes: number[]) => sizes.reduce((sum, size) => sum + size, 0) / sizes.length;

/**
 * Tells someone pushing a wheel or trackpad from what a trackpad goes on sending
 * after a flick, which only gets weaker. Browsers do not say which is which.
 */
export function watchPushes(): (turn: number, now: number) => Push {
  let sizes: number[] = [];
  let last = -Infinity;

  return (turn, now) => {
    const size = Math.abs(turn);
    const isRested = now - last > rest;
    last = now;
    if (!size) return undefined;
    if (isRested) {
      sizes = [size];
      return 'new';
    }
    const recent = average(sizes.slice(-5));
    const wasSpeedingUp = sizes.length < 5;
    sizes = [...sizes, size].slice(-memory);
    if (!wasSpeedingUp && size > 12 && size > recent * 1.8) {
      sizes = [size];
      return 'new';
    }
    const isWeakening = average(sizes.slice(-4)) < average(sizes) * 0.98;
    return size > softest && !isWeakening ? 'held' : undefined;
  };
}
