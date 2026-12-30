import { offerComments, sayCommentsAreMissing, showComments } from './comments';
import { offerLikes } from './likes';
import { countView } from './views';

/** Nothing here holds up reading: it starts once the page is quiet. */
async function welcomeReaders(): Promise<void> {
  try {
    await (await import('../../../shared/firebase')).checkApp();
    const database = await import('./database');
    offerComments(database);
    await Promise.allSettled([showComments(database), countView(database), offerLikes(database)]);
  } catch {
    sayCommentsAreMissing();
  }
}

const whenQuiet = window.requestIdleCallback ?? ((run: () => void) => setTimeout(run, 200));
whenQuiet(() => void welcomeReaders());
