import { browserId, hasLiked, hasViewed, rememberLike, rememberView, sessionId } from './memory';
import { isLive, record } from './page';
import type { Comment } from './readers';

const find = <T extends Element>(selector: string) => document.querySelector<T>(selector)!;
const { post = '', slug = '' } = find<HTMLElement>('.reading').dataset;
const plural = (count: number, one: string) => `${count} ${one}${count === 1 ? '' : 's'}`;
const copyNotice = 'Switched off on this copy of the site.';

/** Keeps the progress bar and the contents list in step with the scroll. */
function followReader(): void {
  const page = document.documentElement;
  const bar = find<HTMLElement>('.progress');
  const links = [...document.querySelectorAll<HTMLAnchorElement>('.contents.wide a')];
  const headings = [...document.querySelectorAll('.prose :is(h2, h3)')];
  const update = () => {
    const distance = page.scrollHeight - innerHeight;
    bar.style.setProperty('--read', String(distance > 0 ? Math.min(1, scrollY / distance) : 0));
    const passed = headings.filter((heading) => heading.getBoundingClientRect().top < innerHeight * 0.35);
    const current = `#${passed.at(-1)?.id}`;
    for (const link of links) {
      if (link.hash === current) link.setAttribute('aria-current', 'true');
      else link.removeAttribute('aria-current');
    }
  };
  addEventListener('scroll', update, { passive: true });
  addEventListener('resize', update);
  update();
}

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

type Readers = typeof import('./readers');

async function showComments(readers: Readers): Promise<void> {
  const list = find('[data-comments]');
  try {
    const comments = await readers.readComments(post);
    list.replaceChildren(
      ...(comments.length ? comments.map(commentCard) : [note('Feel free to leave the first comment. Your engagement means a lot.')]),
    );
    const count = find<HTMLElement>('[data-comment-count]');
    count.textContent = plural(comments.length, 'comment');
    count.hidden = false;
  } catch {
    list.replaceChildren(note('Unable to load comments right now. Please try again shortly.'));
  }
}

async function countView(readers: Readers): Promise<void> {
  const views = await readers.countViews(post);
  const label = find<HTMLElement>('[data-views]');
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

async function offerLikes(readers: Readers): Promise<void> {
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
  find<HTMLElement>('[data-love]').hidden = false;
}

type Field = HTMLInputElement | HTMLTextAreaElement;

const isTooShort = ({ value, minLength }: Field) => value.length < minLength;

/** Browsers count spaces as an answer, and Firestore does not. */
function isFilledIn(form: HTMLFormElement): boolean {
  for (const field of form.querySelectorAll<Field>('input, textarea')) {
    field.value = field.value.trim();
    if (isTooShort(field)) field.setCustomValidity(`Please write at least ${field.minLength} characters.`);
  }
  return form.reportValidity();
}

/** Shows a form and runs `send` on it, telling the reader how it went. */
function offerForm(
  form: HTMLFormElement,
  busyLabel: string,
  explain: (error: unknown) => string | Promise<string>,
  send: (values: FormData) => Promise<string>,
): void {
  const button = form.querySelector<HTMLButtonElement>('button')!;
  const feedback = form.querySelector('.feedback')!;
  const label = button.textContent;
  form.hidden = false;
  form.addEventListener('input', ({ target }) => (target as Field).setCustomValidity(''));
  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    if (!isFilledIn(form)) return;
    if (!isLive) {
      feedback.textContent = copyNotice;
      return;
    }
    button.disabled = true;
    button.textContent = busyLabel;
    feedback.textContent = '';
    try {
      feedback.textContent = await send(new FormData(form));
      form.reset();
    } catch (error) {
      feedback.textContent = await explain(error);
    } finally {
      button.disabled = false;
      button.textContent = label;
    }
  });
}

const text = (values: FormData, name: string) => String(values.get(name) ?? '');

function offerComments(readers: Readers): void {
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

function offerNewsletter(): void {
  const unreachable = 'The newsletter service is unreachable right now. Please try again later.';
  const load = () => import('./newsletter');
  offerForm(
    find('[data-newsletter]'),
    'Subscribing...',
    async (error) => (await load().catch(() => null))?.reasonOf(error) ?? unreachable,
    async (values) => (await load()).subscribe(text(values, 'email')),
  );
}

/** Nothing here holds up reading: it starts once the page is quiet. */
async function welcomeReaders(): Promise<void> {
  try {
    await (await import('./firebase')).checkApp();
    const readers = await import('./readers');
    offerComments(readers);
    await Promise.allSettled([showComments(readers), countView(readers), offerLikes(readers)]);
  } catch {
    find('[data-comments]').replaceChildren(note('Unable to load comments right now. Please try again shortly.'));
  }
}

followReader();
offerNewsletter();
const whenQuiet = window.requestIdleCallback ?? ((run: () => void) => setTimeout(run, 200));
whenQuiet(() => void welcomeReaders());
