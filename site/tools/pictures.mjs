import { createHash } from 'node:crypto';
import { setTimeout as pauseFor } from 'node:timers/promises';

import sharp from 'sharp';

import site from '../../shared/site.json' with { type: 'json' };
import { pictureAddresses } from '../src/lib/markdown.ts';
import { PublishingError } from './posts.mjs';

const attempts = 3;
const resizable = new Set(['jpeg', 'png', 'webp', 'gif', 'tiff']);

/**
 * Looks at every picture the posts show, by the address a post gives it. One
 * that cannot be read is shown without a size and named in `warnings`.
 */
export async function readPictures(posts, { download = fetch, pause = 2000 } = {}) {
  const pictures = {};
  const warnings = [];
  for (const { id, cover, markdown } of posts) {
    for (const written of [cover, ...pictureAddresses(markdown)].filter(Boolean)) {
      if (pictures[written]) continue;
      try {
        pictures[written] = await look(written, { download, pause });
      } catch (error) {
        if (error instanceof PublishingError) throw error;
        pictures[written] = { src: URL.parse(written, site.url)?.href ?? written, canResize: false };
        warnings.push(`The post "${id}" has a picture that cannot be read: ${written} (${error.message})`);
      }
    }
  }
  return { pictures, warnings };
}

async function look(written, { download, pause }) {
  const address = new URL(written, site.url);
  const isOurs = address.host === new URL(site.url).host;
  if (isOurs) address.protocol = 'https:';

  const bytes = await read(address.href, { download, pause, isOurs });
  const { format, autoOrient } = await sharp(bytes).metadata();
  // A picture replaced under the same name gets a new address, so no browser
  // keeps the old one.
  if (isOurs) address.searchParams.set('v', createHash('sha256').update(bytes).digest('hex').slice(0, 12));
  return {
    src: address.href,
    width: autoOrient.width,
    height: autoOrient.height,
    canResize: isOurs && resizable.has(format),
  };
}

/** Our own site being down is no fault of a post, so it stops the build. */
async function read(address, { download, pause, isOurs }) {
  let problem;
  for (let attempt = 1; attempt <= attempts; attempt++) {
    try {
      const response = await download(address, { signal: AbortSignal.timeout(30_000) });
      if (response.ok) return Buffer.from(await response.arrayBuffer());
      problem = new Error(`answered ${response.status}`);
      if (response.status < 500 && response.status !== 429) throw new Refused(problem.message);
    } catch (error) {
      if (error instanceof Refused) throw error;
      problem = error;
    }
    if (attempt < attempts) await pauseFor(pause * attempt);
  }
  if (isOurs) throw new PublishingError(`${address} could not be read: ${problem.message}`);
  throw problem;
}

class Refused extends Error {}
