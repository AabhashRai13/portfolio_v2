import { site } from './site';

/** Only the real site counts visitors and sends what they write. */
export const isLive = location.hostname === new URL(site.url).hostname;
