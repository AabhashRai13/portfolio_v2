import { hang } from './swing';

export type Stage = ReturnType<typeof openStage>;

/** What a story shows: the words of one step, with its room and its picture on the phone. */
export function openStage(story: HTMLElement, isCalm: boolean) {
  const element = story.querySelector<HTMLElement>('.stage')!;
  const steps = [...story.querySelectorAll<HTMLElement>('.step')];
  const pictures = [...story.querySelectorAll<HTMLElement>('[data-step]')];
  const phone = hang(story.querySelector('.swinging')!);
  let current = -1;

  function showPictures(step: number): void {
    for (const picture of pictures) {
      const own = Number(picture.dataset.step);
      picture.classList.toggle('on', step === own || (step === 0 && 'opens' in picture.dataset));
      picture.classList.toggle('playing', step === own);
    }
  }

  function swingPhone(step: number, way: number): void {
    phone.restAt(step === 0 ? -5 : 0);
    phone.push(way);
  }

  function show(step: number): void {
    if (step === current) return;
    const way = current < 0 ? 0 : Math.sign(step - current);
    story.classList.toggle('switching', current > 0 && step > 0);
    story.classList.toggle('begun', step > 0);
    current = step;
    steps.forEach((one, index) => one.classList.toggle('on', index === step));
    showPictures(step);
    element.style.setProperty('--ink', steps[step].style.getPropertyValue('--ink'));
    if (!isCalm) swingPhone(step, way);
  }

  return {
    element,
    steps,
    lastStep: steps.length - 1,
    current: () => current,
    show,
    stepNamed: (hash: string) => steps.findIndex(({ id }) => id && `#${id}` === hash),
  };
}
