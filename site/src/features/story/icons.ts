/** Closed apps wait where their icons are, at the size of an icon. */
export function shrinkOntoIcons(story: HTMLElement): void {
  for (const app of story.querySelectorAll<HTMLElement>('.app')) {
    const icon = story.querySelector<HTMLElement>(`[href="#${app.dataset.app}"] img`)!;
    app.style.setProperty('--small', `${icon.offsetWidth / app.offsetWidth}`);
    app.style.setProperty('--x', `${icon.offsetLeft + (icon.offsetWidth - app.offsetWidth) / 2}px`);
    app.style.setProperty('--y', `${icon.offsetTop + (icon.offsetHeight - app.offsetHeight) / 2}px`);
  }
}

/** The step whose icon on the phone was clicked, as the hash of its address. */
export function iconClicked(click: MouseEvent): string | undefined {
  return (click.target as Element).closest<HTMLAnchorElement>('.home a[href^="#"]')?.hash;
}

/** Decoded before it opens, or the first opening would wait for it. */
export function prepareScreens(story: HTMLElement): void {
  for (const screen of story.querySelectorAll<HTMLImageElement>('.app img')) screen.decode().catch(() => {});
}
