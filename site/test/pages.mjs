// Checks every page of a finished build: npm run build && npm run test:pages
//
// A failure here stops every deploy, so nothing a post says may cause one. What
// a writer should look at is only noted.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { test } from 'node:test';

import { marked } from 'marked';

import { games } from '../src/features/home/games.ts';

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

const structuredDataIn = (html) => JSON.parse(one(html, /<script type="application\/ld\+json">([\s\S]*?)<\/script>/g));
const dataOf = (html) => structuredDataIn(html)['@graph'];
const everyThingIn = (data) =>
  data && typeof data === 'object' ? [data, ...Object.values(data).flatMap(everyThingIn)] : [];
const servedFile = (name) => fs.readFileSync(path.join(served, name), 'utf8');
const pageAt = (route) => pages.find((page) => page.route === route).html;

test('there is a page for every section and post', () => {
  const expected = ['/', '/about', '/contact', '/newsletter', '/work', '/services', '/blog', ...posts.map(({ slug }) => `/blog/${slug}`)];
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
  const html = pageAt('/');
  const graph = JSON.parse(one(html, /<script type="application\/ld\+json">([\s\S]*?)<\/script>/g))['@graph'];
  assert.deepEqual(graph.map((thing) => thing['@type']), ['WebSite', 'ProfilePage']);
  assert.equal(graph[1].mainEntity.jobTitle, site.jobTitle);
  assert.equal(html.split('data-phone-app="/"').length, 2, 'the release writes the folder of the phone here');
});

for (const [whose, route, size] of [
  ['the team apps', '/work', 56],
  ['the games', '/', 52],
]) {
  test(`the icons of ${whose} are sharp on a phone`, () => {
    const icons = [...pageAt(route).matchAll(new RegExp(`<img [^>]*width="${size}"[^>]*>`, 'g'))].map(([icon]) => icon);
    assert.ok(icons.length > 0);
    for (const icon of icons) assert.match(icon, / srcset="[^"]* 2x, [^"]* 3x"/);
  });
}

test('an app is described with the stores its page links to', () => {
  const html = pageAt('/work');
  const apps = dataOf(html)[0].hasPart;
  assert.ok(apps.every((app) => app['@type'] === 'MobileApplication'));
  for (const address of apps.flatMap(({ sameAs = [], url }) => [...sameAs, url])) {
    const link = address.replace(`${site.url}/work`, '').replaceAll('&', '&amp;');
    assert.ok(html.includes(` href="${link}"`), link);
  }
});

test('each app and service has an address of its own on the page', () => {
  for (const route of ['/work', '/services']) {
    const ids = [...pageAt(route).matchAll(/<section class="step" id="([^"]+)"/g)].map(([, id]) => id);
    const addresses = JSON.stringify(dataOf(pageAt(route)));
    assert.ok(ids.length > 0);
    for (const id of ids) assert.ok(addresses.includes(`${site.url}${route}#${id}"`), id);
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
  const guides = ['llms.txt', 'index.md'].map(servedFile);
  for (const { route } of pages.filter(({ route }) => route !== '/' && !isPost(route))) {
    for (const guide of guides) assert.ok(guide.includes(`(${site.url}${route})`), route);
  }
});

test('the Markdown profile describes the services and apps as the pages do', () => {
  const profile = servedFile('index.md');
  assert.ok(profile.includes(`Based in ${site.country}.`));
  const services = dataOf(pageAt('/services'))[0].mainEntity.itemListElement.map(({ itemOffered }) => itemOffered);
  const apps = dataOf(pageAt('/work'))[0].hasPart;
  for (const { name, description } of [...services, ...apps]) {
    for (const words of [name, description]) assert.ok(profile.includes(words), words);
  }
  for (const address of apps.flatMap(({ sameAs = [] }) => sameAs)) assert.ok(profile.includes(`(${address})`), address);
});

test('the guide for AI assistants introduces the site as the home page does', () => {
  assert.ok(servedFile('llms.txt').includes(site.description));
});

/** A post may name any city, and the list on /blog repeats what the posts say. */
const withoutPosts = (html) => html.replace(/<ol class="stories"[\s\S]*?<\/ol>/, '').replace(/"blogPost":[\s\S]*?<\/script>/, '');

test('the site names a country and no city, except in the time zone of its clock', () => {
  const timeZone = 'Australia/Sydney';
  const [, city] = timeZone.split('/');
  const own = pages.filter(({ route }) => !isPost(route)).map(({ route, html }) => [route, withoutPosts(html)]);
  const writtenByHand = ['index.html', 'index.md', 'llms.txt'].map((name) => [name, servedFile(name)]);
  for (const [name, words] of [...own, ...writtenByHand]) assert.ok(!words.replaceAll(timeZone, '').includes(city), name);
});

test('every page is part of the same site and credits the same person', () => {
  for (const { route, html } of pages) {
    for (const [id, type] of [['website', 'WebSite'], ['person', 'Person']]) {
      const named = everyThingIn(dataOf(html)).filter((thing) => thing['@id'] === `${site.url}/#${id}` && thing['@type']);
      assert.ok(named.length > 0, `${route} names no ${id}`);
      for (const thing of named) assert.deepEqual([thing['@type'], thing.name, thing.url], [type, site.name, `${site.url}/`]);
    }
  }
});

test('everything a page refers to is described on some page', () => {
  const things = pages.flatMap(({ html }) => everyThingIn(dataOf(html))).filter((thing) => thing['@id']);
  const described = new Set(things.filter((thing) => thing['@type']).map((thing) => thing['@id']));
  const referredTo = things.filter((thing) => !thing['@type']).map((thing) => thing['@id']);
  assert.ok(referredTo.length > 0);
  for (const id of referredTo) assert.ok(described.has(id), id);
});

test('the video About describes is the one it plays', () => {
  const html = pageAt('/about');
  const id = one(html, / data-video="(.*?)"/g);
  const { url, embedUrl } = dataOf(html)[0].video;
  assert.ok(html.includes(`<a href="${url}" data-video="${id}"`));
  assert.ok(embedUrl.endsWith(`/${id}`));
});

test('the page the games share tells of a game, its maker and the site as the other pages do', () => {
  const html = servedFile('index.html');
  const { name, url, author } = structuredDataIn(html);
  assert.ok(games.some((game) => game.name === name && site.url + game.route === url));
  const person = everyThingIn(dataOf(pageAt('/'))).find((thing) => thing['@type'] === 'Person');
  for (const fact of ['@type', '@id', 'name', 'url']) assert.equal(author[fact], person[fact]);
  const social = { site_name: site.name, image: site.url + site.socialImage, 'image:alt': site.socialImageAlt };
  for (const [tag, content] of Object.entries(social)) assert.ok(html.includes(`<meta property="og:${tag}" content="${content}">`), tag);
});

test('only my own app names me as its author', () => {
  const apps = dataOf(pageAt('/work'))[0].hasPart;
  assert.deepEqual(apps.filter(({ author }) => author).map(({ name }) => name), ['Babe, Get This']);
  assert.ok(apps.every(({ author, contributor }) => !author !== !contributor));
});

test('every section can be reached in two steps from home', () => {
  const linksOn = (route) => [...pageAt(route).matchAll(/ href="(\/[a-z]*)"/g)].map(([, link]) => link);
  const near = new Set(linksOn('/').filter((link) => pages.some(({ route }) => route === link)).flatMap((link) => [link, ...linksOn(link)]));
  for (const { route } of pages.filter(({ route }) => !isPost(route))) assert.ok(near.has(route), route);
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
    const page = wordsOf(text(pageAt(`/blog/${post.slug}`)));
    for (const words of wordsWritten(post.markdown)) {
      assert.ok(words.trim() === '' || page.includes(words), `"${words}" is missing from ${post.slug}`);
    }
  }
});

test('the sitemap lists every page and game, without .html', () => {
  const sitemap = fs.readFileSync(path.join(root, 'sitemap.xml'), 'utf8');
  const listed = [...sitemap.matchAll(/<loc>(.*?)<\/loc>/g)].map(([, address]) => address);
  assert.deepEqual(listed.sort(), [...pages, ...games].map(({ route }) => site.url + route).sort());
});
