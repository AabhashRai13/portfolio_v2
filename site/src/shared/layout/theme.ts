import palettes from '../../../../shared/palettes.json';

type Palette = Record<string, string | string[]>;

const kebab = (name: string) => name.replace(/[A-Z]/g, (letter) => `-${letter.toLowerCase()}`);

const variables = (prefix: string, palette: Palette) =>
  Object.entries(palette).flatMap(([name, colour]) =>
    Array.isArray(colour)
      ? colour.map((stop, index) => `--${prefix}-${kebab(name)}-${index + 1}:${stop}`)
      : [`--${prefix}-${kebab(name)}:${colour}`],
  );

const both = (theme: 'light' | 'dark') =>
  [...variables('home', palettes.home[theme]), ...variables('blog', palettes.blog[theme])].join(';');

/** The app's colours as CSS variables, such as --blog-text-strong. */
export const paletteCss = `:root{color-scheme:light;${both('light')}}:root[data-theme=dark]{color-scheme:dark;${both('dark')}}`;

/** Runs before anything is drawn. The app keeps its choice under the same name. */
export const themeScript = `(()=>{let mode;try{mode=localStorage.getItem('app.themeMode')}catch{}
const dark=mode==='dark'||(mode!=='light'&&matchMedia('(prefers-color-scheme: dark)').matches);
document.documentElement.dataset.theme=dark?'dark':'light'})()`;
