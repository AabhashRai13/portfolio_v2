/** Plays the video in place. YouTube loads nothing until then. */
export function offerVideo(link: HTMLAnchorElement): void {
  link.addEventListener('click', (click) => {
    if (click.metaKey || click.ctrlKey || click.shiftKey) return;
    click.preventDefault();
    const player = document.createElement('iframe');
    player.src = `https://www.youtube-nocookie.com/embed/${link.dataset.video}?autoplay=1&rel=0`;
    player.title = 'Intro video';
    player.allow = 'autoplay; encrypted-media; picture-in-picture; fullscreen';
    link.replaceWith(Object.assign(document.createElement('div'), { className: link.className }));
    document.querySelector('.video')!.append(player);
    player.focus();
  });
}

export function showClock(label: HTMLElement): void {
  const time = new Intl.DateTimeFormat('en-AU', {
    timeZone: 'Australia/Sydney',
    hour: 'numeric',
    minute: '2-digit',
    second: '2-digit',
    hour12: true,
    timeZoneName: 'short',
  });
  const update = () => (label.textContent = `Sydney · ${time.format(new Date())}`);
  update();
  setInterval(update, 1000);
}
