/** What a page tells browsers, search engines and social sites about itself. */
export interface PageInfo {
  route: string;
  title: string;
  description: string;
  image?: string;
  imageAlt?: string;
  type?: 'website' | 'article';
  /** What analytics calls the page, when that is not its route. */
  screen?: string;
  /** The page as schema.org describes it. */
  data: Record<string, unknown>[];
}
