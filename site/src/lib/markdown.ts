import { Marked, type Tokens } from 'marked';

export interface Picture {
  src: string;
  width: number;
  height: number;
}

export interface Heading {
  id: string;
  text: string;
  level: number;
}

const escape = (text: string) =>
  text.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

const plain = (html: string) =>
  html
    .replace(/<[^>]*>/g, '')
    .replace(/&#39;/g, "'")
    .replace(/&quot;/g, '"')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&amp;/g, '&');

const slugOf = (text: string) =>
  text
    .toLowerCase()
    .replace(/[^a-z0-9\s-]/g, '')
    .replace(/\s+/g, '-')
    .replace(/-+/g, '-')
    .replace(/^-|-$/g, '');

/**
 * An article as HTML, with its h2 and h3 headings for the table of contents.
 * Posts open with their title, which the page already shows, so that goes.
 * `prepare` finds each picture's size, so the text does not jump as it loads.
 */
export async function renderArticle(
  markdown: string,
  prepare: (address: string) => Promise<Picture>,
): Promise<{ html: string; headings: Heading[] }> {
  const headings: Heading[] = [];
  const pictures = new Map<string, Picture>();
  const uses = new Map<string, number>();
  const idFor = (text: string) => {
    const slug = slugOf(text) || 'section';
    const count = uses.get(slug) ?? 0;
    uses.set(slug, count + 1);
    return count ? `${slug}-${count}` : slug;
  };

  const marked = new Marked({
    gfm: true,
    async: true,
    async walkTokens(token) {
      if (token.type === 'image') pictures.set(token.href, await prepare(token.href));
    },
    renderer: {
      html: ({ text }: Tokens.HTML | Tokens.Tag) => escape(text),
      heading({ tokens, depth }: Tokens.Heading) {
        const html = this.parser.parseInline(tokens);
        const level = Math.max(2, depth);
        const text = plain(html);
        const id = idFor(text);
        if (level <= 3) headings.push({ id, text, level });
        return `<h${level} id="${id}">${html}</h${level}>\n`;
      },
      image({ href, text }: Tokens.Image) {
        const { src, width, height } = pictures.get(href)!;
        return `<img src="${escape(src)}" alt="${escape(text)}" width="${width}" height="${height}" loading="lazy" decoding="async">`;
      },
      link({ href, tokens }: Tokens.Link) {
        const text = this.parser.parseInline(tokens);
        return /^(https?:|mailto:|\/|#)/i.test(href) ? `<a href="${escape(href)}">${text}</a>` : text;
      },
      table({ header, rows }: Tokens.Table) {
        const row = (cells: Tokens.TableCell[], tag: string) =>
          `<tr>${cells.map((cell) => `<${tag}>${this.parser.parseInline(cell.tokens)}</${tag}>`).join('')}</tr>`;
        return `<div class="table"><table><thead>${row(header, 'th')}</thead><tbody>${rows.map((cells) => row(cells, 'td')).join('')}</tbody></table></div>\n`;
      },
    },
  });

  const body = markdown.replace(/^\s*#\s+[^\n]*\n+(?:---\s*\n)?/, '');
  return { html: await marked.parse(body), headings };
}
