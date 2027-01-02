export function showClock(label: HTMLElement): void {
  const place = label.textContent;
  const time = new Intl.DateTimeFormat('en-AU', {
    timeZone: 'Australia/Sydney',
    hour: 'numeric',
    minute: '2-digit',
    second: '2-digit',
    hour12: true,
    timeZoneName: 'short',
  });
  const update = () => (label.textContent = `${place} · ${time.format(new Date())}`);
  update();
  setInterval(update, 1000);
}
