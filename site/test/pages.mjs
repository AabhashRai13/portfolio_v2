// Checks every page of a finished build: npm run build && npm run test:pages
//
// A failure here stops every deploy, so nothing a post says may cause one. What
// a writer should look at is only noted.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { test } from 'node:test';

import { marked } from 'marked';

const root = new URL('../dist/', import.meta.url).pathname;
const site = JSON.parse(fs.readFileSync(new URL('../../shared/site.json', import.meta.url), 'utf8'));
const { posts, pictures } = JSON.parse(fs.readFileSync(new URL('../snapshot.json', import.meta.url), 'utf8'));
const served = new URL('../../web/', import.meta.url).pathname;
const rules = fs.readFileSync(path.join(served, '.htaccess'), 'utf8');
const appRoutes = [...rules.matchAll(/RewriteRule (\S+) \/pages\/game\.html \[L\]/g)].map(([, pattern]) => new RegExp(pattern));

const files = fs.readdirSync(root, { recursive: true }).map(String);
const pages = files
  .filter((file) => file.endsWith('.html'))
  .map((file) => ({ route: file === 'index.html' ? '/' : `/${file.slice(0, -'.html'.length)}`, html: fs.readFileSync(path.join(root, file), 'utf8') }));

const one = (html, pattern) => {
  const found = [...html.matchAll(pattern)].map((match) => match[1]);
  assert.equal(found.length, 1, `expected one ${pattern}, found ${found.length}`);
  return found[0];
};
const isPost = (route) => route.startsWith('/blog/');
const article = /<article class="card prose">[\s\S]*?<\/article>/;
const picturesWithoutSize = Object.values(pictures).filter(({ width }) => !width).map(({ src }) => src);
const text = (html) => html.replace(/<(script|style)[\s\S]*?<\/\1>/g, '').replace(/<[^>]+>/g, ' ');

const dataOf = (html) => JSON.parse(one(html, /<script type="application\/ld\+json">([\s\S]*?)<\/script>/g))['@graph'];
const namesIn = (folder) => fs.readdirSync(new URL(`../src/content/${folder}/`, import.meta.url)).map((file) => path.basename(file, '.md'));

test('there is a page for every post, case study and service', () => {
  const expected = [
    '/',
    '/about',
    '/contact',
    '/newsletter',
    '/work',
    '/work/all',
    '/blog',
    ...posts.map(({ slug }) => `/blog/${slug}`),
    ...namesIn('work').map((name) => `/work/${name}`),
    '/services',
    ...namesIn('services').map((name) => `/services/${name}`),
  ];
  assert.deepEqual(pages.map(({ route }) => route).sort(), expected.sort());
});

test('the server has a rule for every page', () => {
  const pageRules = [...rules.matchAll(/RewriteRule (\S+) \/pages\/\$1\.html \[L\]/g)].map(([, pattern]) => new RegExp(pattern));
  for (const { route } of pages.filter(({ route }) => route !== '/')) assert.ok(pageRules.some((pattern) => pattern.test(route.slice(1))), route);
});

for (const { route, html } of pages) {
  test(`${route} says what it is and where it lives`, () => {
    one(html, /<h1[^>]*>([\s\S]*?)<\/h1>/g);
    assert.ok(one(html, /<title>(.*?)<\/title>/g).length > 10);
    assert.ok(one(html, /<meta name="description" content="(.*?)"/g).length > (isPost(route) ? 0 : 50));
    assert.equal(one(html, /<link rel="canonical" href="(.*?)"/g), site.url + route);
    assert.equal(one(html, /<meta property="og:url" content="(.*?)"/g), site.url + route);
    assert.ok(dataOf(html).length);
  });

  test(`${route} has a trail of at least two steps, or none`, () => {
    const trail = dataOf(html).find((thing) => thing['@type'] === 'BreadcrumbList');
    assert.ok(!trail || trail.itemListElement.length > 1);
  });

  test(`${route} links only to pages and files that exist`, (t) => {
    const linksIn = (part) => new Set([...part.matchAll(/ (?:href|src)="(\/(?!\/)[^"#?]*)/g)].map(([, link]) => link));
    const exists = (link) =>
      !link.endsWith('.html') &&
      (pages.some((page) => page.route === link) ||
        appRoutes.some((pattern) => pattern.test(link.slice(1))) ||
        [root, served].some((folder) => fs.existsSync(path.join(folder, link))));
    const written = html.match(article)?.[0] ?? '';
    for (const link of linksIn(html.replace(article, ''))) assert.ok(exists(link), `${route} links to ${link}`);
    for (const link of linksIn(written)) {
      if (!exists(link) && !link.startsWith('/blog-media/')) t.diagnostic(`the post links to ${link}, which is not there`);
    }
  });

  test(`${route} uses no id twice`, () => {
    const ids = [...html.matchAll(/<[^>]* id="(.*?)"/g)].map(([, id]) => id);
    assert.deepEqual(ids.filter((id, index) => ids.indexOf(id) !== index), []);
  });

  test(`${route} describes its pictures and skips no heading level`, () => {
    for (const [picture] of html.matchAll(/<img(?:[^>"]|"[^"]*")*>/g)) {
      assert.match(picture, / alt[= >]/, picture);
      if (picturesWithoutSize.some((src) => picture.includes(` src="${src.replaceAll('&', '&amp;')}"`))) continue;
      for (const size of [/ width="?\d/, / height="?\d/]) assert.match(picture, size, 'the page would jump as this loads');
    }
    const levels = [...html.matchAll(/<h([1-6])[ >]/g)].map(([, level]) => Number(level));
    levels.forEach((level, index) => assert.ok(!index || level <= levels[index - 1] + 1, `h${level} after h${levels[index - 1]}`));
  });
}

test('home introduces its owner to search engines, and has one phone to fill', () => {
  const { html } = pages.find(({ route }) => route === '/');
  const graph = JSON.parse(one(html, /<script type="application\/ld\+json">([\s\S]*?)<\/script>/g))['@graph'];
  assert.deepEqual(graph.map((thing) => thing['@type']), ['WebSite', 'ProfilePage']);
  assert.equal(graph[1].mainEntity.jobTitle, site.jobTitle);
  assert.equal(html.split('data-phone-app="/"').length, 2, 'the release writes the folder of the phone here');
});

test('a service recommends the posts it names, and leaves out one that is not published', () => {
  for (const name of namesIn('services')) {
    const written = fs.readFileSync(new URL(`../src/content/services/${name}.md`, import.meta.url), 'utf8');
    const named = written.match(/^reading: \[(.*)\]$/m)?.[1].split(', ') ?? [];
    const published = named.filter((slug) => posts.some((post) => post.slug === slug));
    const { html } = pages.find(({ route }) => route === `/services/${name}`);
    const linked = [...html.matchAll(/ href="\/blog\/([^"]+)"/g)].map(([, slug]) => slug);
    assert.deepEqual(linked.sort(), published.sort());
    assert.equal(html.includes('Further reading'), published.length > 0);
  }
});

test('the icons of all projects are sharp on a phone', () => {
  const { html } = pages.find(({ route }) => route === '/work/all');
  const icons = [...html.matchAll(/<img [^>]*width="56"[^>]*>/g)].map(([icon]) => icon);
  assert.ok(icons.length > 0);
  for (const icon of icons) assert.match(icon, / srcset="[^"]* 2x, [^"]* 3x"/);
});

test('a case study is about an app, and the app is what the stores list', () => {
  for (const { route, html } of pages.filter(({ route }) => namesIn('work').includes(route.replace('/work/', '')))) {
    const study = dataOf(html).find((thing) => thing['@type'] === 'CreativeWork');
    assert.equal(study.sameAs, undefined, route);
    assert.equal(study.about['@type'], 'MobileApplication');
    for (const address of study.about.sameAs ?? []) assert.ok(html.includes(` href="${address}"`), address);
  }
});

test('the fonts at the top of a page are asked for before its styles are read', () => {
  const styles = files.filter((file) => file.endsWith('.css')).map((file) => fs.readFileSync(path.join(root, file), 'utf8')).join();
  for (const { route, html } of pages) {
    const fonts = [...html.matchAll(/<link rel="preload" href="([^"]+)" as="font"[^>]* crossorigin/g)].map(([, font]) => font);
    assert.equal(fonts.length, 3, route);
    for (const font of fonts) assert.ok(styles.includes(font), `${font} is not the file the styles use`);
  }
});

test('the guides for crawlers know every page that is not a post', () => {
  const guides = ['llms.txt', 'index.md'].map((name) => fs.readFileSync(path.join(served, name), 'utf8'));
  const home = pages.find(({ route }) => route === '/').html;
  for (const { route } of pages.filter(({ route }) => route !== '/' && !isPost(route))) {
    for (const guide of guides) assert.ok(guide.includes(`(${site.url}${route})`), route);
    if (route.lastIndexOf('/') === 0) assert.ok(home.includes(` href="${route}"`), `${route} is not on the home page`);
  }
});

test('no two pages share a title or a description, posts aside', () => {
  for (const pattern of [/<title>(.*?)<\/title>/g, /<meta name="description" content="(.*?)"/g]) {
    const all = pages.filter(({ route }) => !isPost(route)).map(({ html }) => one(html, pattern));
    assert.equal(new Set(all).size, all.length);
  }
});

/** Everything a post says, piece by piece. */
function wordsWritten(markdown) {
  const pieces = [];
  marked.walkTokens(marked.lexer(markdown), (token) => {
    if (token.type === 'image') token.tokens = [];
    if (['text', 'codespan', 'code', 'html'].includes(token.type) && !token.tokens) pieces.push(token.text);
  });
  return pieces.map(wordsOf);
}

/** Letters and digits only, since the page writes the rest in its own way. */
const wordsOf = (words) =>
  ` ${words.replaceAll('&amp;', '&').replace(/https?:\/\/(www\.)?|&#?\w+;/g, ' ').match(/[\p{L}\p{N}\p{M}]+/gu)?.join(' ') ?? ''} `;

test('each post is in its page, readable without JavaScript', () => {
  for (const post of posts) {
    const page = wordsOf(text(pages.find(({ route }) => route === `/blog/${post.slug}`).html));
    for (const words of wordsWritten(post.markdown)) {
      assert.ok(words.trim() === '' || page.includes(words), `"${words}" is missing from ${post.slug}`);
    }
  }
});

test('the sitemap lists every page, without .html', () => {
  const sitemap = fs.readFileSync(path.join(root, 'sitemap.xml'), 'utf8');
  const listed = [...sitemap.matchAll(/<loc>(.*?)<\/loc>/g)].map(([, address]) => address);
  assert.deepEqual(listed.sort(), pages.map(({ route }) => site.url + route).sort());
});
