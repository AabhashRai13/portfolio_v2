/** Keeps the progress bar and the contents list in step with the scroll. */
export function followReader(): void {
  const page = document.documentElement;
  const bar = document.querySelector<HTMLElement>('.progress')!;
  const links = [...document.querySelectorAll<HTMLAnchorElement>('.contents.wide a')];
  const headings = [...document.querySelectorAll('.prose :is(h2, h3)')];
  let current: string | undefined;
  // It measures before it changes anything, or the browser would lay the page out again.
  const update = () => {
    const distance = page.scrollHeight - innerHeight;
    const passed = headings.filter((heading) => heading.getBoundingClientRect().top < innerHeight * 0.35);
    const reached = `#${passed.at(-1)?.id}`;
    bar.style.setProperty('--read', String(distance > 0 ? Math.min(1, scrollY / distance) : 0));
    if (reached === current) return;
    current = reached;
    for (const link of links) {
      if (link.hash === current) link.setAttribute('aria-current', 'true');
      else link.removeAttribute('aria-current');
    }
  };
  addEventListener('scroll', update, { passive: true });
  addEventListener('resize', update);
  update();
}
