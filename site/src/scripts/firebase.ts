import { initializeApp } from 'firebase/app';

import { site } from '../lib/site';
import { isLive } from './page';

export const app = initializeApp(site.firebase);

const siteKey: string | undefined = import.meta.env.PUBLIC_APP_CHECK_SITE_KEY;

/** Shared, so that whoever asks first waits as long as whoever asks last. */
let checking: Promise<void> | undefined;

/** Lets every later request prove to Firebase that it comes from the real site. */
export const checkApp = () => (checking ??= startChecking());

async function startChecking(): Promise<void> {
  if (!isLive || !siteKey) return;
  const { initializeAppCheck, ReCaptchaEnterpriseProvider } = await import('firebase/app-check');
  initializeAppCheck(app, { provider: new ReCaptchaEnterpriseProvider(siteKey), isTokenAutoRefreshEnabled: true });
}
