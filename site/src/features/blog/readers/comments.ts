import { record } from '../../../shared/analytics';
import { offerForm, text } from '../../../shared/forms/forms';
import { find, plural, post, slug, type Readers } from './reading';
import type { Comment } from './readers';

function commentCard({ name, message, at }: Comment): HTMLElement {
  const card = document.createElement('article');
  card.className = 'card comment';
  const author = document.createElement('strong');
  author.textContent = name;
  card.append(author);
  if (at) {
    const time = document.createElement('time');
    time.dateTime = at.toISOString();
    time.textContent = at.toLocaleString('en-US', { dateStyle: 'medium', timeStyle: 'short' });
    card.append(time);
  }
  const words = document.createElement('p');
  words.textContent = message;
  card.append(words);
  return card;
}

function note(text: string): HTMLElement {
  const paragraph = document.createElement('p');
  paragraph.textContent = text;
  return paragraph;
}

export const sayCommentsAreMissing = () =>
  find('[data-comments]').replaceChildren(note('Unable to load comments right now. Please try again shortly.'));

export async function showComments(readers: Readers): Promise<void> {
  const list = find('[data-comments]');
  try {
    const comments = await readers.readComments(post);
    list.replaceChildren(
      ...(comments.length ? comments.map(commentCard) : [note('Feel free to leave the first comment. Your engagement means a lot.')]),
    );
    const count = find('[data-comment-count]');
    count.textContent = plural(comments.length, 'comment');
    count.hidden = false;
  } catch {
    sayCommentsAreMissing();
  }
}

export function offerComments(readers: Readers): void {
  offerForm(
    find('[data-comment-form]'),
    'Sending...',
    () => 'Unable to post your comment right now. Please try again later.',
    async (values) => {
      await readers.addComment(post, text(values, 'name'), text(values, 'message'));
      record('blog_comment_submitted', { slug });
      return 'Comment submitted for review. It will appear once approved.';
    },
  );
}
