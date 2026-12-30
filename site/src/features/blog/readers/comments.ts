import { record } from '../../../shared/analytics';
import { find } from '../../../shared/find';
import { offerForm, text } from '../../../shared/forms/forms';
import { plural } from '../../../shared/plural';
import type { Comment, Database } from './database';
import { post, slug } from './post-on-page';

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

export async function showComments(database: Database): Promise<void> {
  const list = find('[data-comments]');
  try {
    const comments = await database.readComments(post);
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

export function offerComments(database: Database): void {
  offerForm(
    find('[data-comment-form]'),
    'Sending...',
    () => 'Unable to post your comment right now. Please try again later.',
    async (values) => {
      await database.addComment(post, text(values, 'name'), text(values, 'message'));
      record('blog_comment_submitted', { slug });
      return 'Comment submitted for review. It will appear once approved.';
    },
  );
}
