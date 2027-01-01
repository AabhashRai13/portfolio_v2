export const find = <T extends Element = HTMLElement>(selector: string) => document.querySelector<T>(selector)!;
