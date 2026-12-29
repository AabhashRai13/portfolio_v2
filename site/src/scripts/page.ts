import { site } from '../lib/site';

export const isLive = location.hostname === new URL(site.url).hostname;

type Gtag = (...args: unknown[]) => void;

/** Records an event, on the live site only. */
export function record(event: string, details: Record<string, string> = {}): void {
  if (isLive) gtag('event', event, details);
}

const queue = ((window as unknown as { dataLayer: unknown[] }).dataLayer ??= []);
const gtag: Gtag = function () {
  // Google's script reads the arguments object itself, not an array.
  queue.push(arguments);
};

function startAnalytics(): void {
  const script = document.createElement('script');
  script.async = true;
  script.src = `https://www.googletagmanager.com/gtag/js?id=${site.analyticsId}`;
  document.head.append(script);
  gtag('js', new Date());
  gtag('config', site.analyticsId);
  gtag('event', 'screen_view', { screen_name: document.documentElement.dataset.screen });
}

function offerThemes(): void {
  const button = document.querySelector<HTMLButtonElement>('.theme')!;
  button.hidden = false;
  button.addEventListener('click', () => {
    const root = document.documentElement;
    const next = root.dataset.theme === 'dark' ? 'light' : 'dark';
    root.dataset.theme = next;
    try {
      localStorage.setItem('app.themeMode', next);
    } catch {
      // Without storage the choice lasts for this page.
    }
  });
}

const knownSites: Record<string, string> = {
  'github.com': 'github',
  'linkedin.com': 'linkedin',
  'instagram.com': 'instagram',
  'youtube.com': 'youtube',
  'youtu.be': 'youtube',
};

export function recordLeaving({ hostname }: { hostname: string }): void {
  const host = hostname.replace(/^www\./, '');
  record('outbound_click', { destination: knownSites[host] ?? host });
}

function recordClicks(): void {
  document.addEventListener('click', (click) => {
    const link = (click.target as Element).closest('a');
    if (!link) return;
    if (link.dataset.event) record(link.dataset.event);
    else if (link.host && link.host !== location.host) recordLeaving(link);
  });
}

/** Early versions of the site installed one, which would keep serving old files. */
async function removeOldServiceWorkers(): Promise<void> {
  if (!('serviceWorker' in navigator)) return;
  const workers = await navigator.serviceWorker.getRegistrations();
  if (!workers.length) return;
  await Promise.all(workers.map((worker) => worker.unregister()));
  await Promise.all((await caches.keys()).map((name) => caches.delete(name)));
}

offerThemes();
recordClicks();
if (isLive) startAnalytics();
void removeOldServiceWorkers();
