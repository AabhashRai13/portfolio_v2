import { initializeApp } from 'firebase/app';

import { site } from '../lib/site';
import { isLive } from './page';

export const app = initializeApp(site.firebase);

const siteKey: string | undefined = import.meta.env.PUBLIC_APP_CHECK_SITE_KEY;

/** Proves to Firebase that a request comes from the real site. */
export async function checkApp(): Promise<void> {
  if (!isLive || !siteKey) return;
  const { initializeAppCheck, ReCaptchaEnterpriseProvider } = await import('firebase/app-check');
  initializeAppCheck(app, { provider: new ReCaptchaEnterpriseProvider(siteKey), isTokenAutoRefreshEnabled: true });
}
