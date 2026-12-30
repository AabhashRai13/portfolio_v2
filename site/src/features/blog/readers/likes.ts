import { record } from '../../../shared/analytics';
import { copyNotice } from '../../../shared/forms/forms';
import { isLive } from '../../../shared/live';
import { browserId, hasLiked, rememberLike } from './memory';
import { find, post, slug, type Readers } from './reading';

export async function offerLikes(readers: Readers): Promise<void> {
  let likes = await readers.countLikes(post);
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
      await readers.addLike(post, browserId());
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
