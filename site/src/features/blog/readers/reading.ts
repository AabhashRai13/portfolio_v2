export type Readers = typeof import('./readers');

export const find = <T extends Element = HTMLElement>(selector: string) => document.querySelector<T>(selector)!;

/** The post that is being read. */
export const { post = '', slug = '' } = find('.reading').dataset;

export const plural = (count: number, one: string) => `${count} ${one}${count === 1 ? '' : 's'}`;
