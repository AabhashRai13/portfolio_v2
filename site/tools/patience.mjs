import { setTimeout as pauseFor } from 'node:timers/promises';

/** An answer that asking again will not change. */
export class Refused extends Error {}

/** Tries again after each failure, and waits twice as long every time. */
export async function patiently(action, { attempts, pause }) {
  for (let attempt = 1; ; attempt++) {
    try {
      return await action();
    } catch (error) {
      if (error instanceof Refused || attempt === attempts) throw error;
      await pauseFor(pause * 2 ** (attempt - 1));
    }
  }
}
