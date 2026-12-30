import { isLive } from './live';
import { site } from './site';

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

export function startAnalytics(): void {
  if (!isLive) return;
  const script = document.createElement('script');
  script.async = true;
  script.src = `https://www.googletagmanager.com/gtag/js?id=${site.analyticsId}`;
  document.head.append(script);
  gtag('js', new Date());
  gtag('config', site.analyticsId);
  gtag('event', 'screen_view', { screen_name: document.documentElement.dataset.screen });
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

export function recordClicks(): void {
  document.addEventListener('click', (click) => {
    const link = (click.target as Element).closest('a');
    if (!link) return;
    if (link.dataset.event) record(link.dataset.event);
    else if (link.host && link.host !== location.host) recordLeaving(link);
  });
}
