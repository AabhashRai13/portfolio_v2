/**
 * Lets each group arrive one by one, once, when it is scrolled to. What can be
 * seen as the page opens stays as it is.
 */
export function revealGroups(groups: Iterable<HTMLElement>): void {
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  const watcher = new IntersectionObserver(
    (seen) => {
      for (const { isIntersecting, target } of seen) {
        if (!isIntersecting) continue;
        target.classList.remove('waiting');
        watcher.unobserve(target);
      }
    },
    { rootMargin: '0px 0px -15%' },
  );
  for (const group of groups) {
    if (group.getBoundingClientRect().top < innerHeight) continue;
    [...group.children].forEach((child, index) => (child as HTMLElement).style.setProperty('--turn', `${index}`));
    group.classList.add('reveals', 'waiting');
    watcher.observe(group);
  }
}
