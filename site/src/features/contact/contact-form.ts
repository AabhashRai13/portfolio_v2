import { record } from '../../shared/analytics';
import { offerForm, text } from '../../shared/forms/forms';
import { sendMessage } from './send-message';

/** The page of ours a visitor came from, such as a service. */
function cameFrom(): string {
  const previous = document.referrer && new URL(document.referrer);
  return previous && previous.origin === location.origin ? previous.pathname : 'elsewhere';
}

/** Checkboxes, unlike radio buttons, let a visitor take their choice back. */
function allowOneTopic(form: HTMLFormElement): void {
  const topics = [...form.querySelectorAll<HTMLInputElement>('[name=topic]')];
  for (const chosen of topics) {
    chosen.addEventListener('change', () => {
      for (const topic of topics) if (topic !== chosen) topic.checked = false;
    });
  }
}

export function offerContact(form: HTMLFormElement, ownEmail: string): void {
  allowOneTopic(form);
  offerForm(
    form,
    'Sending…',
    () => `That did not go through. Please write to ${ownEmail} instead.`,
    async (values) => {
      const email = text(values, 'email');
      const topic = text(values, 'topic');
      const words = text(values, 'message');
      await sendMessage(text(values, 'name'), email, topic ? `Topic: ${topic}\n\n${words}` : words);
      record('contact_submitted', { came_from: cameFrom() });
      return `Got it. I'll reply to ${email} within one business day.`;
    },
  );
}
