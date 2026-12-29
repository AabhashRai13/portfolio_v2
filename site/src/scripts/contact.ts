import { offerForm, text } from './forms';
import { record } from './page';

const sender = {
  service_id: import.meta.env.PUBLIC_EMAILJS_SERVICE_ID,
  template_id: import.meta.env.PUBLIC_EMAILJS_TEMPLATE_ID,
  user_id: import.meta.env.PUBLIC_EMAILJS_PUBLIC_KEY,
};

export async function sendMessage(name: string, email: string, message: string): Promise<void> {
  const response = await fetch('https://api.emailjs.com/api/v1.0/email/send', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ ...sender, template_params: { name, email, message } }),
    signal: AbortSignal.timeout(20_000),
  });
  if (!response.ok) throw new Error(`EmailJS answered ${response.status}`);
}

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
