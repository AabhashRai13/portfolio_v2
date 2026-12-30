/** Less than this is a finger that came to rest, in pixels. */
const leastDistance = 4;
/** After this long without a turn the fingers have left, in milliseconds like the rest. */
const rest = 180;
/** Nobody pushes twice within this. */
const soonest = 380;
/** A push may still gain speed for this long. */
const longestStart = 450;
/** The speed is averaged over this, or every uneven turn would count. */
const smoothing = 45;
/** No trackpad sends this seldom, but a wheel with notches does. */
const notchGap = 45;
const timePerNotchedStep = 700;

/**
 * Tells when someone pushes a wheel or trackpad: once for each push, however long,
 * hard or uneven. A trackpad goes on sending when the fingers have left, and browsers
 * do not say so. It only gets slower then, so a speed that had fallen and clearly rises
 * again is a new push.
 */
export function watchPushes(): (turn: number, now: number) => boolean {
  let last = -Infinity;
  let way = 0;
  let distance = 0;
  let gaps: number[] = [];
  let speed = 0;
  let fastest = 0;
  let slowestSince = Infinity;
  let pushedAt: number | undefined;

  function begin(turn: number): void {
    way = Math.sign(turn);
    distance = 0;
    gaps = [];
    speed = 0;
    pushedAt = undefined;
  }

  function push(now: number): true {
    pushedAt = now;
    fastest = speed;
    slowestSince = Infinity;
    return true;
  }

  function measure(turn: number, gap: number): void {
    const time = Math.min(rest, Math.max(4, gap));
    distance += turn * way;
    gaps = [...gaps, gap].slice(-5);
    speed += (Math.abs(turn) / time - speed) * (1 - Math.exp(-time / smoothing));
  }

  function hasRisenAgain(sincePush: number): boolean {
    if (speed > fastest && sincePush < longestStart) {
      fastest = speed;
      slowestSince = Infinity;
    }
    if (speed < fastest * 0.6) slowestSince = Math.min(slowestSince, speed);
    return speed > slowestSince * 2.8 + 0.14;
  }

  const hasNotches = () => gaps.length > 3 && gaps.filter((gap) => gap > notchGap).length >= gaps.length - 1;

  return (turn, now) => {
    const gap = now - last;
    last = now;
    if (!turn) return false;
    const isTurnedRound = way !== 0 && Math.sign(turn) !== way && Math.abs(turn) >= leastDistance;
    if (gap > rest || isTurnedRound) begin(turn);
    measure(turn, gap);
    if (pushedAt === undefined) return distance >= leastDistance && push(now);
    const sincePush = now - pushedAt;
    if (hasNotches()) return sincePush > timePerNotchedStep && push(now);
    return hasRisenAgain(sincePush) && sincePush > soonest && push(now);
  };
}
