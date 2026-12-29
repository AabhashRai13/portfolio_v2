import { getFunctions, httpsCallable } from 'firebase/functions';

import { app } from './firebase';

const subscribeCall = httpsCallable<{ email: string }, { result?: string }>(
  getFunctions(app, 'australia-southeast1'),
  'subscribeToNewsletter',
);

/** Signs a reader up and says how it went. */
export async function subscribe(email: string): Promise<string> {
  const { data } = await subscribeCall({ email });
  return data.result === 'already_subscribed' ? "You're already subscribed." : "You're on the list! Check your inbox to confirm.";
}
