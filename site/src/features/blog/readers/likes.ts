import { record } from '../../../shared/analytics';
import { find } from '../../../shared/find';
import { copyNotice } from '../../../shared/forms/forms';
import { isLive } from '../../../shared/live';
import type { Database } from './database';
import { browserId, hasLiked, rememberLike } from './memory';
import { post, slug } from './post-on-page';

export async function offerLikes(database: Database): Promise<void> {
  let likes = await database.countLikes(post);
  const button = find<HTMLButtonElement>('[data-like]');
  const feedback = find('[data-like-feedback]');
  const show = () => {
    const liked = hasLiked(slug);
    button.textContent = `${liked ? '♥ Liked' : '♡ Like'} · ${likes}`;
    button.setAttribute('aria-pressed', String(liked));
    button.disabled = liked;
  };
  button.addEventListener('click', async () => {
    if (!isLive) {
      feedback.textContent = copyNotice;
      return;
    }
    button.disabled = true;
    try {
      await database.addLike(post, browserId());
      rememberLike(slug);
      likes++;
      record('blog_post_liked', { slug });
      feedback.textContent = 'You left a kind mark here. Thank you.';
      show();
    } catch {
      button.disabled = false;
      feedback.textContent = 'Unable to register your like right now. Please try again later.';
    }
  });
  show();
  find('[data-love]').hidden = false;
}
