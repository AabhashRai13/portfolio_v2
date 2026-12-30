export function offerThemes(): void {
  const button = document.querySelector<HTMLButtonElement>('.theme')!;
  button.hidden = false;
  button.addEventListener('click', () => {
    const root = document.documentElement;
    const next = root.dataset.theme === 'dark' ? 'light' : 'dark';
    root.dataset.theme = next;
    try {
      localStorage.setItem('app.themeMode', next);
    } catch {
      // Without storage the choice lasts for this page.
    }
  });
}
