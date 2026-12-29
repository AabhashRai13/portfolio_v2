// Checks every page of a finished build: npm run build && npm run test:pages
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { test } from 'node:test';

const root = new URL('../dist/', import.meta.url).pathname;
const site = JSON.parse(fs.readFileSync(new URL('../../shared/site.json', import.meta.url), 'utf8'));
const { posts } = JSON.parse(fs.readFileSync(new URL('../snapshot.json', import.meta.url), 'utf8'));
const served = new URL('../../web/', import.meta.url).pathname;
const rules = fs.readFileSync(path.join(served, '.htaccess'), 'utf8');
const appRoutes = [...rules.matchAll(/RewriteRule (\S+) \/index\.html \[L\]/g)].map(([, pattern]) => new RegExp(pattern));

const files = fs.readdirSync(root, { recursive: true }).map(String);
const pages = files
  .filter((file) => file.endsWith('.html'))
  .map((file) => ({ route: `/${file.slice(0, -'.html'.length)}`, html: fs.readFileSync(path.join(root, file), 'utf8') }));

const one = (html, pattern) => {
  const found = [...html.matchAll(pattern)].map((match) => match[1]);
  assert.equal(found.length, 1, `expected one ${pattern}, found ${found.length}`);
  return found[0];
};
const text = (html) => html.replace(/<(script|style)[\s\S]*?<\/\1>/g, '').replace(/<[^>]+>/g, ' ');

const namesIn = (folder) => fs.readdirSync(new URL(`../src/content/${folder}/`, import.meta.url)).map((file) => path.basename(file, '.md'));

test('there is a page for every post, case study and service', () => {
  const expected = [
    '/about',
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
  for (const { route } of pages) assert.ok(pageRules.some((pattern) => pattern.test(route.slice(1))), route);
});

for (const { route, html } of pages) {
  test(`${route} says what it is and where it lives`, () => {
    one(html, /<h1[^>]*>([\s\S]*?)<\/h1>/g);
    assert.ok(one(html, /<title>(.*?)<\/title>/g).length > 10);
    assert.ok(one(html, /<meta name="description" content="(.*?)"/g).length > 50);
    assert.equal(one(html, /<link rel="canonical" href="(.*?)"/g), site.url + route);
    assert.equal(one(html, /<meta property="og:url" content="(.*?)"/g), site.url + route);
    const data = JSON.parse(one(html, /<script type="application\/ld\+json">([\s\S]*?)<\/script>/g));
    assert.ok(data['@graph'].length);
  });

  test(`${route} links only to pages and files that exist`, () => {
    const links = [...html.matchAll(/(?:href|src)="(\/[^"#?]*)/g)].map(([, link]) => link);
    for (const link of new Set(links)) {
      const exists =
        link === '/' ||
        pages.some((page) => page.route === link) ||
        appRoutes.some((pattern) => pattern.test(link.slice(1))) ||
        [root, served].some((folder) => fs.existsSync(path.join(folder, link)));
      assert.ok(exists && !link.endsWith('.html'), `${route} links to ${link}`);
    }
  });

  test(`${route} describes its pictures and skips no heading level`, () => {
    for (const [picture] of html.matchAll(/<img(?:[^>"]|"[^"]*")*>/g)) {
      assert.match(picture, / alt[= >]/, picture);
      for (const size of [/ width="?\d/, / height="?\d/]) assert.match(picture, size, 'the page would jump as this loads');
    }
    const levels = [...html.matchAll(/<h([1-6])[ >]/g)].map(([, level]) => Number(level));
    levels.forEach((level, index) => assert.ok(!index || level <= levels[index - 1] + 1, `h${level} after h${levels[index - 1]}`));
  });
}

test('no two pages share a title or a description', () => {
  for (const pattern of [/<title>(.*?)<\/title>/g, /<meta name="description" content="(.*?)"/g]) {
    const all = pages.map(({ html }) => one(html, pattern));
    assert.equal(new Set(all).size, all.length);
  }
});

test('each post is in its page, readable without JavaScript', () => {
  for (const post of posts) {
    const words = text(pages.find(({ route }) => route === `/blog/${post.slug}`).html).replace(/\s+/g, ' ');
    const last = post.markdown.split('\n').filter((line) => /^[A-Z][a-z ,']{30,}/.test(line)).at(-1).match(/^[A-Za-z ,']+/)[0].trim();
    assert.ok(words.includes(last), `"${last}" is missing from ${post.slug}`);
  }
});

test('the sitemap lists the home page and every HTML page, without .html', () => {
  const sitemap = fs.readFileSync(path.join(root, 'sitemap.xml'), 'utf8');
  const listed = [...sitemap.matchAll(/<loc>(.*?)<\/loc>/g)].map(([, address]) => address);
  assert.deepEqual(listed.sort(), [`${site.url}/`, ...pages.map(({ route }) => site.url + route)].sort());
});
