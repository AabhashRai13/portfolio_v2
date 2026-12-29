const turnEvery = 5000;
const swipeDistance = 40;

/** Gathers the posters round the middle one, and lets a visitor turn them. */
export function startCarousel(root: HTMLElement): void {
  const stage = root.querySelector<HTMLElement>('.stage')!;
  const slides = [...stage.querySelectorAll('li')];
  const pills = root.querySelector<HTMLElement>('.pills')!;
  const calm = matchMedia('(prefers-reduced-motion: reduce)');
  let middle = 0;
  let swiped = false;

  const show = (next: number) => {
    middle = (next + slides.length) % slides.length;
    slides.forEach((slide, index) => {
      const steps = (index - middle + slides.length) % slides.length;
      slide.dataset.place = steps === 0 ? 'middle' : steps === 1 ? 'right' : 'left';
      slide.querySelector('a')!.tabIndex = steps === 0 ? 0 : -1;
      slide.ariaHidden = steps === 0 ? null : 'true';
    });
    [...pills.children].forEach((pill, index) => pill.toggleAttribute('aria-current', index === middle));
  };

  slides.forEach((slide, index) =>
    slide.addEventListener('click', (click) => {
      if (index === middle && !swiped) return;
      click.preventDefault();
      if (!swiped) show(index);
    }),
  );
  [...pills.children].forEach((pill, index) => pill.addEventListener('click', () => show(index)));
  for (const [name, step] of [['previous', -1], ['next', 1]] as const) {
    const arrow = stage.querySelector<HTMLButtonElement>(`.${name}`)!;
    arrow.hidden = false;
    arrow.addEventListener('click', () => show(middle + step));
  }
  root.addEventListener('keydown', ({ key }) => {
    if (key === 'ArrowLeft') show(middle - 1);
    if (key === 'ArrowRight') show(middle + 1);
  });

  let from = 0;
  stage.addEventListener('pointerdown', ({ clientX }) => {
    from = clientX;
    swiped = false;
  });
  stage.addEventListener('pointerup', ({ clientX }) => {
    const moved = clientX - from;
    swiped = Math.abs(moved) > swipeDistance;
    if (swiped) show(middle - Math.sign(moved));
  });

  const isBusy = () => root.matches(':hover, :focus-within') || calm.matches || document.hidden;
  setInterval(() => isBusy() || show(middle + 1), turnEvery);

  pills.hidden = false;
  stage.classList.add('turning');
  show(0);
}
