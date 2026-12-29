import { Marked, type Token, type Tokens } from 'marked';

export interface Picture {
  src: string;
  /** Unknown when the picture could not be read. */
  width?: number;
  height?: number;
}

export interface Heading {
  id: string;
  text: string;
  level: number;
}

const escape = (text: string) =>
  text.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

const unescape = (html: string) =>
  html
    .replace(/&#39;/g, "'")
    .replace(/&quot;/g, '"')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&amp;/g, '&');

const plain = (html: string) => unescape(html.replace(/<[^>]*>/g, ''));

const slugOf = (text: string) =>
  text
    .toLowerCase()
    .replace(/[^a-z0-9\s-]/g, '')
    .replace(/\s+/g, '-')
    .replace(/-+/g, '-')
    .replace(/^-|-$/g, '');

const wordsOf = (text: string) => unescape(text).toLowerCase().match(/[\p{L}\p{N}]+/gu)?.join(' ') ?? text.trim();

/** Posts open with their title, which the page already shows. */
function withoutTitle(tokens: Token[], title: string): Token[] {
  const index = tokens.findIndex(
    (token) => token.type === 'heading' && token.depth === 1 && wordsOf(token.text) === wordsOf(title),
  );
  if (index < 0) return tokens;
  const after = tokens.slice(index + 1);
  if (after[0]?.type === 'space') after.shift();
  if (after[0]?.type === 'hr') after.shift();
  return [...tokens.slice(0, index), ...after];
}

/** Ids of the page around the article. */
const idsInUse = ['content', 'comments', 'comments-title', 'newsletter-email'];

function idGiver(): (text: string) => string {
  const taken = new Set(idsInUse);
  return (text) => {
    const slug = slugOf(text) || 'section';
    let id = slug;
    for (let count = 1; taken.has(id); count++) id = `${slug}-${count}`;
    taken.add(id);
    return id;
  };
}

/** Levels from 2 that skip none, whatever levels the writer picked. */
function levelGiver(): (depth: number) => number {
  const above: number[] = [];
  return (depth) => {
    while (above.length && above.at(-1)! >= depth) above.pop();
    above.push(depth);
    return Math.min(above.length + 1, 6);
  };
}

const isAddress = (text: string) => /^https?:\/\/\S+$/i.test(text);
const withoutScheme = (address: string) => address.replace(/^https?:\/\/(www\.)?/i, '');

/** Every picture in an article, by the address the renderer asks for. */
export function pictureAddresses(markdown: string): string[] {
  const reader = new Marked();
  const addresses: string[] = [];
  reader.walkTokens(reader.lexer(markdown), (token) => {
    if (token.type === 'image') addresses.push(unescape(token.href));
  });
  return addresses;
}

/**
 * An article as HTML, with its h2 and h3 headings for the table of contents.
 * `prepare` finds each picture's size, so the text does not jump as it loads.
 */
export async function renderArticle(
  markdown: string,
  title: string,
  prepare: (address: string) => Promise<Picture>,
): Promise<{ html: string; headings: Heading[] }> {
  const headings: Heading[] = [];
  const pictures = new Map<string, Picture>();
  const idFor = idGiver();
  const levelFor = levelGiver();

  const marked = new Marked({
    gfm: true,
    async: true,
    hooks: { processAllTokens: (tokens) => withoutTitle(tokens, title) },
    async walkTokens(token) {
      if (token.type === 'link' || token.type === 'image') token.href = unescape(token.href);
      if (token.type === 'image') pictures.set(token.href, await prepare(token.href));
    },
    renderer: {
      html: ({ text }: Tokens.HTML | Tokens.Tag) => escape(text),
      heading({ tokens, depth }: Tokens.Heading) {
        const html = this.parser.parseInline(tokens);
        const level = levelFor(depth);
        const text = plain(html);
        const id = idFor(text);
        if (level <= 3) headings.push({ id, text, level });
        return `<h${level} id="${id}">${html}</h${level}>\n`;
      },
      image({ href, text }: Tokens.Image) {
        const { src, width, height } = pictures.get(href)!;
        const size = width && height ? ` width="${width}" height="${height}"` : '';
        return `<img src="${escape(src)}" alt="${escape(text)}"${size} loading="lazy" decoding="async">`;
      },
      link({ href, tokens }: Tokens.Link) {
        const text = this.parser.parseInline(tokens);
        const shown = isAddress(text) ? withoutScheme(text) : text;
        return /^(https?:|mailto:|\/|#)/i.test(href) ? `<a href="${escape(href)}">${shown}</a>` : text;
      },
      table({ header, rows }: Tokens.Table) {
        const row = (cells: Tokens.TableCell[], tag: string) =>
          `<tr>${cells.map((cell) => `<${tag}>${this.parser.parseInline(cell.tokens)}</${tag}>`).join('')}</tr>`;
        return `<div class="table"><table><thead>${row(header, 'th')}</thead><tbody>${rows.map((cells) => row(cells, 'td')).join('')}</tbody></table></div>\n`;
      },
    },
  });

  return { html: await marked.parse(markdown), headings };
}
