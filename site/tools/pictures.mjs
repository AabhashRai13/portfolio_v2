import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';

import sharp from 'sharp';

import site from '../../shared/site.json' with { type: 'json' };
import { pictureAddresses } from '../src/features/blog/markdown.ts';
import { patiently, Refused } from './patience.mjs';
import { PublishingError } from './posts.mjs';

const resizable = new Set(['jpeg', 'png', 'webp', 'gif', 'tiff']);

/**
 * Looks at every picture the posts show, by the address a post gives it. One
 * that cannot be read is shown without a size and named in `warnings`. Our own
 * come along in `files`, so the build has them without asking the site again.
 */
export async function readPictures(posts, { download = fetch, pause = 2000 } = {}) {
  const pictures = {};
  const files = {};
  const warnings = [];
  for (const { id, cover, markdown } of posts) {
    for (const written of [cover, ...pictureAddresses(markdown)].filter(Boolean)) {
      if (pictures[written]) continue;
      try {
        const { bytes, ...picture } = await look(written, { download, pause });
        pictures[written] = picture;
        if (picture.file) files[picture.file] = bytes;
      } catch (error) {
        if (error instanceof PublishingError) throw error;
        pictures[written] = { src: URL.parse(written, site.url)?.href ?? written };
        warnings.push(`The post "${id}" has a picture that cannot be read: ${written} (${error.message})`);
      }
    }
  }
  return { pictures, files, warnings };
}

/** Puts the files where src/features/blog/posts.ts finds them, in place of any before. */
export function savePictures(files) {
  const folder = new URL('../snapshot-pictures/', import.meta.url).pathname;
  fs.rmSync(folder, { recursive: true, force: true });
  fs.mkdirSync(folder);
  for (const [name, bytes] of Object.entries(files)) fs.writeFileSync(path.join(folder, name), bytes);
}

async function look(written, { download, pause }) {
  const address = new URL(written, site.url);
  const isOurs = address.host === new URL(site.url).host;
  if (isOurs) address.protocol = 'https:';

  const bytes = await read(address.href, { download, pause, isOurs });
  const { format, autoOrient } = await sharp(bytes).metadata();
  const size = { width: autoOrient.width, height: autoOrient.height };
  if (!isOurs) return { src: address.href, ...size };

  // A picture replaced under the same name gets a new address, so no browser
  // keeps the old one.
  const version = createHash('sha256').update(bytes).digest('hex').slice(0, 12);
  address.searchParams.set('v', version);
  const picture = { src: address.href, ...size };
  const name = path.parse(address.pathname).name.replace(/[^\w-]+/g, '-');
  return resizable.has(format) ? { ...picture, file: `${name}-${version}.${format}`, bytes } : picture;
}

/** Our own site being down is no fault of a post, so it stops the build. */
async function read(address, { download, pause, isOurs }) {
  const attempt = async () => {
    const response = await download(address, { signal: AbortSignal.timeout(30_000) });
    if (response.ok) return Buffer.from(await response.arrayBuffer());
    const isPassing = response.status >= 500 || response.status === 429;
    throw new (isPassing ? Error : Refused)(`answered ${response.status}`);
  };
  try {
    return await patiently(attempt, { attempts: isOurs ? 6 : 3, pause });
  } catch (error) {
    if (isOurs && !(error instanceof Refused)) {
      throw new PublishingError(`${address} could not be read: ${error.message}`);
    }
    throw error;
  }
}
