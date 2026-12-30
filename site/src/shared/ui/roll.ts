/** Lets the letters of a link roll up when it is pointed at. */
export function rollLetters(link: HTMLAnchorElement): void {
  const words = link.textContent!.trim();
  let count = 0;
  const letters = (word: string) =>
    [...word].map((letter) => {
      const slot = document.createElement('i');
      slot.textContent = slot.dataset.letter = letter;
      slot.style.setProperty('--turn', `${count++}`);
      return slot;
    });
  const rolling = words.split(' ').flatMap((word) => {
    const part = document.createElement('b');
    part.append(...letters(word));
    return [part, ' '];
  });
  link.setAttribute('aria-label', words);
  link.replaceChildren(...rolling);
}
