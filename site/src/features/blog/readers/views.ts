import { record } from '../../../shared/analytics';
import { isLive } from '../../../shared/live';
import { hasViewed, rememberView, sessionId } from './memory';
import { find, plural, post, slug, type Readers } from './reading';

export async function countView(readers: Readers): Promise<void> {
  const views = await readers.countViews(post);
  const label = find('[data-views]');
  const show = (count: number) => {
    label.textContent = plural(count, 'read');
    label.hidden = false;
  };
  if (await addView(readers)) show(views + 1);
  else show(views);
}

async function addView(readers: Readers): Promise<boolean> {
  if (!isLive || hasViewed(slug)) return false;
  try {
    await readers.addView(post, sessionId());
  } catch {
    return false;
  }
  rememberView(slug);
  record('blog_post_viewed', { slug });
  return true;
}
