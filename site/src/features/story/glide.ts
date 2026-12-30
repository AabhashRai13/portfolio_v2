const duration = 650;

const easeOut = (part: number) => 1 - (1 - part) ** 4;

export const jump = (top: number) => scrollTo({ top, behavior: 'instant' });

/** Moves the page by itself, and can be sent elsewhere on the way. */
export function pageGlider(): { glideTo(top: number): void; stop(): void; isGliding(): boolean } {
  let current = 0;
  let isGliding = false;

  function glideTo(top: number): void {
    const glide = ++current;
    const from = scrollY;
    const start = performance.now();
    isGliding = true;
    const move = (now: number) => {
      if (glide !== current) return;
      const part = Math.min(1, Math.max(0, (now - start) / duration));
      jump(from + (top - from) * easeOut(part));
      isGliding = part < 1;
      if (isGliding) requestAnimationFrame(move);
    };
    requestAnimationFrame(move);
  }

  function stop(): void {
    current++;
    isGliding = false;
  }

  return { glideTo, stop, isGliding: () => isGliding };
}
