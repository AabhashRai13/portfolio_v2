import type { Journey } from './journey';
import type { Places } from './places';

const wayOfKey: Record<string, number> = { ArrowDown: 1, PageDown: 1, ArrowUp: -1, PageUp: -1 };

function wayOf({ key, shiftKey, target }: KeyboardEvent): number | undefined {
  const isSpace = key === ' ' && !(target as Element).closest('button, a, summary');
  if (isSpace) return shiftKey ? -1 : 1;
  return wayOfKey[key];
}

/** One press of a key is one step, and a key held down waits for each step to play. */
export function followKeys(journey: Journey, places: Places): void {
  addEventListener('keydown', (event) => {
    if (event.altKey || event.ctrlKey || event.metaKey || places.isBelow()) return;
    const way = wayOf(event);
    if (!way) return;
    event.preventDefault();
    const isTooSoon = event.repeat && (journey.hasJustStepped() || journey.isGliding());
    if (!isTooSoon) journey.move(way);
  });
}
