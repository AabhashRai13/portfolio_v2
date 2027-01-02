# Architecture decisions

The choices that shape this codebase, and why they were made.

## Feature-first Clean Architecture

Each feature of the Flutter code in `lib/` owns the `data`, `domain` and `presentation`
folders it needs. Domain is pure Dart, and presentation reaches saved data and the backend
only through the interfaces in `domain`. A backend can change without touching a screen,
and controllers can be tested without one.

The HTML pages in `site/` are grouped the same way, without the layers: a folder in
`site/src/features/` holds everything one part of the site needs, from its markup to its
scripts, styles and data. The files in `site/src/pages/` only give each address its feature.

## `Command<T>` instead of a state management package

Async actions are a small `ChangeNotifier` that exposes `data`, `isLoading` and
`error`, and views bind to it with `ListenableBuilder`. The site is mostly content,
so a larger framework would add more boilerplate than it saves.

## `get_it` only at the edges

Dependencies are passed through constructors. The service locator is read where the
app is put together, mainly the router. Controllers are registered as factories, so
a form never keeps old text between visits.

## Pages are HTML, and Flutter is for what moves

Every page is HTML from `site/`, for the same reason as the blog. Flutter draws two
things: the phone on the home page and the games. They are separate builds from the same
code, `lib/main_phone.dart` and `lib/main.dart`, so the phone brings no game and no
Firebase with it.

The home page arrives with a phone drawn in CSS, whose tiles are ordinary links. On a
window at least 1000 px wide, `site/src/features/home/phone/phone.ts` loads Flutter and swaps the real
phone in. If that fails the drawing stays, and a narrower window never downloads Flutter.
The page owns the address, the theme, analytics and the contact service; the phone tells
it what happened through `lib/phone/phone_host.dart`.

Flutter's box covers the whole first screen, or its edge would cut off a dragged phone.
The box lets every pointer through, and only the phone itself stops them: its semantics
node is opaque, which is what the browser goes by. Around the phone the page scrolls,
takes clicks and lets its words be selected as if Flutter were not there.
`npm run test:phone` tries that with the real build.

Only the Latin letters of Poppins ship with the apps. When someone types another script or
an emoji in the phone's contact form, Flutter fetches a Noto font for it from Google. That
is accepted: hosting the hundreds of files Flutter may ask for is not worth it, and without
them such a message would show as empty boxes. Nothing but CanvasKit comes from Google
otherwise.

## Project data lives in the code

Projects change a few times a year, and every merge already deploys. The apps are in
`site/src/features/work/apps.ts` and the services in `site/src/features/services/services.ts`.

## One push moves one step

Work and Services hold a stage in place while a phone opens one app after another. Tying
that to the scroll position made it as jagged as the wheel, and a flick of a trackpad flew
past two apps. So a push of the wheel, a trackpad, a finger or a key moves one step, however
hard it is, and the step plays on its own clock. Only `transform` and `opacity` change.

Browsers do not tell a push from what a trackpad goes on sending afterwards.
`site/src/features/story/pushes.ts` tells them apart by speed, which only falls once the fingers
have left. Real swipes are uneven, and a tidy curve in a test hides that, so its tests use
thousands of uneven ones from `site/test/gestures.mjs`.

The page still has its full length, so the scroll bar and an address such as `/work#sadaqa`
work. A search in the page finds the words of a step but does not show it. Without
JavaScript, or when the script never arrives, the steps stand below each other. For someone
who asked for less motion the page scrolls as usual and the steps change at once.

## The newsletter key stays on the server

Sign-ups go through a Cloud Function, so the Buttondown key never reaches a browser. The function only accepts calls that pass App Check.

## The blog is HTML, written before anyone asks for it

Flutter draws a page as a picture, so search engines and AI assistants found no text in
it. Articles are now HTML files that Astro writes from the posts in Firestore, in `site/`.
Likes, comments, views and sign-ups load afterwards, against the same data as before.

The build reads the posts once, checks that none is missing or malformed, and compares
them with what is live. A post that is gone stops the deploy until it is named in
`removed_posts`, because the deploy would delete its page. A renamed post redirects from
its old address. A daily check deploys when the posts have changed.

Only a post that is missing or malformed may stop a deploy. How one is written may not, so
the page checks are strict about what the code makes and only note what a writer should
look at, such as a dead link. `npm run test:odd-posts` keeps it that way.

The snapshot also downloads every picture, so the build itself needs no network. It tries
our own site for about a minute before it gives up and stops the deploy. Ours are made
smaller by the build, and their address holds a hash of their contents, so one replaced
under the same name reaches readers who have the old one. Another site's picture stays
where it is. One that cannot be read is shown without a size, with a warning in the run.

What the app and the HTML pages share, such as colours and contact details, is in
`shared/`. The app keeps its own copy of what it uses, and a test fails when the two differ.

## Path URLs on Hostinger

Pages use clean paths such as `/blog/my-post`. `web/.htaccess` lists the app's routes
and sends those to `index.html`; every other missing address answers 404. Each page has
one address, so `www`, `.html` endings and trailing slashes redirect to it. The rules are
tested in a real Apache, though Hostinger runs LiteSpeed, so each deploy also checks the
live site.

Search engines are verified with a DNS record. A verification file ending in `.html`
would be redirected away from its address.

## Each build of an app has its own folder

The apps are served from `/phone-app/<hash>/` and `/game-app/<hash>/`, named after their
contents, while pages keep
their addresses. Browsers can then keep every file for a year, and an update can never
mix old files with new. The previous build stays for one more deploy, for pages someone
already has open. The audio package does not know about this folder, so the game gives it
the whole address of each sound.

## Deploys go one at a time, and new files go first

Merging into `main` runs `.github/workflows/deploy.yml`. Deploys queue and are never
cut short. New files go up first, then the pages that use them, then the server rules,
then the home page, and old files are deleted last, so a stalled upload leaves the site
working. The home page waits for the rules because older ones answer every address of the
app with it.
`blog-media/`, where blog images are uploaded by hand, is never touched.

A merge deploys whether or not its checks have finished, so the deploy runs the tests
again, those in Chrome and in Safari's engine included, before it stores anything. Those
get a second try: most of them play gestures in real time, and a busy runner can spoil one.

Safari's engine comes from Playwright's server. A page that is wrong in it stops the
deploy, but a day when it cannot be fetched only leaves a warning in the run. The checks
of the pull request look at the pages in it too, and an outage elsewhere must not keep a
fix from going live.

Each release is stored before it is uploaded, so one that goes wrong half way can still
be fetched. After the upload every file on the live site is compared with what was sent.
To go back, run "Deploy the live site" from the Actions tab with `rollback_to` set to a
release id. The ids are on the `site-releases` pre-release and in the live
`deploy-manifest.json`. A stored release may have failed its check, so look at its run
first. A rollback builds nothing. The next deploy of `main` replaces it.

A deploy stops when the live site does not say which release it is, because it could then
drop a post without anyone noticing. A rollback goes on, since a broken site may be the
reason for it, but only with `accept_post_changes`.

## Copies of the site stay quiet

Anywhere but `aabhashrai.com`, the app records no visits, likes or comments, and sends
no mail. Trying a build locally cannot touch real data.
