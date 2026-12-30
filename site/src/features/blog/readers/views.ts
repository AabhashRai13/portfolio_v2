import { record } from '../../../shared/analytics';
import { find } from '../../../shared/find';
import { isLive } from '../../../shared/live';
import { plural } from '../../../shared/plural';
import type { Database } from './database';
import { hasViewed, rememberView, sessionId } from './memory';
import { post, slug } from './post-on-page';

export async function countView(database: Database): Promise<void> {
  const views = await database.countViews(post);
  const label = find('[data-views]');
  const show = (count: number) => {
    label.textContent = plural(count, 'read');
    label.hidden = false;
  };
  if (await addView(database)) show(views + 1);
  else show(views);
}

async function addView(database: Database): Promise<boolean> {
  if (!isLive || hasViewed(slug)) return false;
  try {
    await database.addView(post, sessionId());
  } catch {
    return false;
  }
  rememberView(slug);
  record('blog_post_viewed', { slug });
  return true;
}
