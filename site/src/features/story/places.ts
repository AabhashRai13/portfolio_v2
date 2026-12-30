export type Places = ReturnType<typeof placesIn>;

/** Where the page stands for each part of a story. The window can change size, so it measures every time. */
export function placesIn(story: HTMLElement, lastStep: number) {
  const lengthOfStage = () => story.offsetHeight - innerHeight;
  const endOfStage = () => story.offsetTop + lengthOfStage();
  const endOfStory = () => Math.min(story.offsetTop + story.offsetHeight, document.documentElement.scrollHeight - innerHeight);

  return {
    endOfStage,
    endOfStory,
    placeOf: (step: number) => story.offsetTop + (step * lengthOfStage()) / lastStep,
    isPinned: () => scrollY <= endOfStage() + 1,
    isBelow: () => scrollY >= endOfStory() - 1,
    nearestStep: () => {
      const nearest = Math.round(((scrollY - story.offsetTop) / lengthOfStage()) * lastStep);
      return Math.min(lastStep, Math.max(0, nearest));
    },
  };
}
