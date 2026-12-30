/** Plays the video in place. YouTube loads nothing until then. */
export function offerVideo(link: HTMLAnchorElement): void {
  link.addEventListener('click', (click) => {
    if (click.metaKey || click.ctrlKey || click.shiftKey) return;
    click.preventDefault();
    // Playing it here is not leaving for YouTube, which analytics.ts would record.
    click.stopPropagation();
    const player = document.createElement('iframe');
    player.src = `https://www.youtube-nocookie.com/embed/${link.dataset.video}?autoplay=1&rel=0`;
    player.title = 'Intro video';
    player.allow = 'autoplay; encrypted-media; picture-in-picture; fullscreen';
    link.replaceWith(player);
    player.focus();
  });
}
