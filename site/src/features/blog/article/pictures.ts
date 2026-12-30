import { getImage } from 'astro:assets';

import type { Picture } from '../markdown';
import { originalOf, pictures } from '../posts';

/** Twice the width of the text, for sharp screens. */
const widestPicture = 1344;

/** A picture of a post, at the size the article shows it. */
export async function pictureInArticle(address: string): Promise<Picture> {
  const picture = pictures[address];
  const original = originalOf(picture);
  if (!original) return picture;
  const width = Math.min(picture.width!, widestPicture);
  const height = Math.round((picture.height! * width) / picture.width!);
  const { src } = await getImage({ src: original, width, height, format: 'webp' });
  return { src, width, height };
}
