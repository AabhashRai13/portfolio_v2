const duration = 700;

const ease = (part: number) => (part < 0.5 ? 4 * part ** 3 : 1 - (2 - 2 * part) ** 3 / 2);

export const jump = (top: number) => scrollTo({ top, behavior: 'instant' });

/**
 * Moves the page by itself. Until `isQuiet`, what is left of a flick stays without
 * effect, or it would carry the page on once it has arrived.
 */
export function pageGlider(isQuiet: () => boolean) {
  const root = document.documentElement;
  let isGliding = false;

  function letGo(): void {
    if (isQuiet()) root.classList.remove('held');
    else setTimeout(letGo, 45);
  }

  function glideTo(top: number): void {
    const from = scrollY;
    const start = performance.now();
    isGliding = true;
    root.classList.add('held');
    const move = (now: number) => {
      const part = Math.min(1, Math.max(0, (now - start) / duration));
      jump(from + (top - from) * ease(part));
      if (part < 1) return void requestAnimationFrame(move);
      isGliding = false;
      letGo();
    };
    requestAnimationFrame(move);
  }

  return { glideTo, isGliding: () => isGliding };
}
