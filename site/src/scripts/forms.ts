import { isLive } from './page';

export const copyNotice = 'Switched off on this copy of the site.';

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
export function offerForm(
  form: HTMLFormElement,
  busyLabel: string,
  explain: (error: unknown) => string | Promise<string>,
  send: (values: FormData) => Promise<string>,
): void {
  const button = form.querySelector<HTMLButtonElement>('button')!;
  const feedback = form.querySelector<HTMLElement>('.feedback')!;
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
    const wasOnButton = document.activeElement === button;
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
    // A disabled button loses the focus, and the next Tab would start at the top.
    if (wasOnButton && document.activeElement === document.body) feedback.focus();
  });
}

export const text = (values: FormData, name: string) => String(values.get(name) ?? '');

export function offerNewsletter(form: HTMLFormElement): void {
  const unreachable = 'The newsletter service is unreachable right now. Please try again later.';
  const load = () => import('./newsletter');
  offerForm(
    form,
    'Subscribing...',
    async (error) => (await load().catch(() => null))?.reasonOf(error) ?? unreachable,
    async (values) => (await load()).subscribe(text(values, 'email')),
  );
}
