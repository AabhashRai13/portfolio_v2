import { offerForm, text } from '../../shared/forms/forms';

const unreachable = 'The newsletter service is unreachable right now. Please try again later.';
/** In Safari a script that failed to load stays lost until the page is loaded again. */
const incomplete = 'Part of this page did not load. Please reload it and try again.';

export function offerNewsletter(form: HTMLFormElement): void {
  const load = () => import('./subscribe');
  offerForm(
    form,
    'Subscribing...',
    async (error) => (isFailedImport(error) ? incomplete : ((await load()).reasonOf(error) ?? unreachable)),
    async (values) => (await load()).subscribe(text(values, 'email')),
  );
}

const isFailedImport = (error: unknown) => error instanceof TypeError;
