import { FirebaseError } from 'firebase/app';
import { getFunctions, httpsCallable } from 'firebase/functions';

import { app, checkApp } from '../../shared/firebase';

const subscribeCall = httpsCallable<{ email: string }, { result?: string }>(
  getFunctions(app, 'australia-southeast1'),
  'subscribeToNewsletter',
);

/** Signs a reader up and says how it went. */
export async function subscribe(email: string): Promise<string> {
  await checkApp();
  const { data } = await subscribeCall({ email });
  return data.result === 'already_subscribed' ? "You're already subscribed." : "You're on the list! Check your inbox to confirm.";
}

/** What the reader can do about it, when the address itself was refused. */
export function reasonOf(error: unknown): string | undefined {
  if (!(error instanceof FirebaseError) || error.code !== 'functions/invalid-argument') return undefined;
  const statusFromFirebase = / \[\d+\]$/;
  return error.message.replace(statusFromFirebase, '');
}
