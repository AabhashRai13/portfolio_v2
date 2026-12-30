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
