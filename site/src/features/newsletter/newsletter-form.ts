import { offerForm, text } from '../../shared/forms/forms';

export function offerNewsletter(form: HTMLFormElement): void {
  const unreachable = 'The newsletter service is unreachable right now. Please try again later.';
  const load = () => import('./subscribe');
  offerForm(
    form,
    'Subscribing...',
    async (error) => (await load().catch(() => null))?.reasonOf(error) ?? unreachable,
    async (values) => (await load()).subscribe(text(values, 'email')),
  );
}
