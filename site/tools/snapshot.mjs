// Reads the published posts once, for every page, list and sitemap to share.
//
//   node tools/snapshot.mjs --live <deploy-manifest.json> [--removed slug,slug]
//   node tools/snapshot.mjs --nothing-live
import fs from 'node:fs';
import { parseArgs } from 'node:util';

import { patiently } from './patience.mjs';
import { readPictures, savePictures } from './pictures.mjs';
import { publicationHash, PublishingError, readPublishedPosts, reconcile } from './posts.mjs';

const { values: options } = parseArgs({
  options: {
    live: { type: 'string' },
    'nothing-live': { type: 'boolean', default: false },
    removed: { type: 'string', default: '' },
    output: { type: 'string', default: 'snapshot.json' },
  },
});

const site = JSON.parse(fs.readFileSync(new URL('../../shared/site.json', import.meta.url), 'utf8'));
const { projectId, apiKey } = site.firebase;

async function askFirestore(method, body) {
  const address = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents:${method}?key=${apiKey}`;
  const ask = () =>
    fetch(address, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(30_000),
    });
  const response = await patiently(ask, { attempts: 6, pause: 2000 });
  const reply = await response.json();
  if (!response.ok) {
    const error = Array.isArray(reply) ? reply[0]?.error : reply.error;
    throw new PublishingError(`Firestore answered ${response.status}: ${error?.message ?? 'no reason given'}`);
  }
  return reply;
}

function livePosts() {
  if (options['nothing-live']) return [];
  if (!options.live) throw new PublishingError('Say what is live with --live, or that nothing is with --nothing-live.');
  // A site from before the blog was HTML has a manifest without posts.
  return JSON.parse(fs.readFileSync(options.live, 'utf8')).posts ?? [];
}

try {
  const removed = options.removed.split(',').map((slug) => slug.trim()).filter(Boolean);
  const { posts, redirects } = reconcile(await readPublishedPosts(askFirestore), livePosts(), removed);
  const { pictures, files, warnings } = await readPictures(posts);
  for (const warning of warnings) console.warn(`::warning::${warning}`);
  const snapshot = { hash: publicationHash(posts, pictures), posts, redirects, pictures };
  savePictures(files);
  fs.writeFileSync(options.output, `${JSON.stringify(snapshot, null, 2)}\n`);
  console.log(`${posts.length} posts, ${redirects.length} redirects.`);
} catch (error) {
  console.error(error instanceof PublishingError ? error.message : error);
  process.exitCode = 1;
}
