<div align="center">

# Aabhash Rai — Portfolio

**My personal site, built in Flutter Web.**

[![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-backed-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![Live](https://img.shields.io/badge/live-aabhashrai.com-1f6feb)](https://aabhashrai.com)

[**Visit the live site →**](https://aabhashrai.com)

</div>

---

## What's inside

Plain HTML pages, written by Astro in `site/`: home, work and case studies, services,
about, contact, the newsletter, and a blog whose posts come from Firestore. Flutter Web
draws what moves: the phone you can pick up on the home page, and Bunk, a third-person
stealth game, not linked from the site yet, in which you sneak out of school past three
rivals and two teachers. Backend is Firebase
(Firestore + Analytics + App Check). Deploys automatically to Hostinger on every PR merged to
`main`.

## Stack

Flutter · Dart · `go_router` · `get_it` · `dartz` · Firebase · `flame` · Astro

## Architecture in a nutshell

Feature-first Clean Architecture — each feature owns its own `data / domain /
presentation` slice. Domain is pure Dart, repositories return `Either<Failure, T>`,
and UI state is driven by a small custom `Command<T>` primitive over `ChangeNotifier`
(no global state framework needed). The reasons are in
[Architecture decisions](docs/architecture_decisions.md).

## Folder structure

```
lib/
├── app/             # Composition root: routing, DI, root widget
├── core/            # Shared primitives: Command<T>, errors, theme, services
├── constants/       # Colors, sizes, breakpoints
├── phone/           # The phone on the home page, and what it tells the page
└── features/
    ├── landing/         # the phone, its tiles and how it moves
    ├── contact/
    └── neon_protocol/
        ├── data/         # the school's map, story, saved settings
        ├── domain/       # game rules in pure Dart
        └── presentation/ # controllers, engine (Flame), views, widgets
```

## Run it locally

```bash
flutter pub get
flutter run -d chrome    # the games
cd site && npm install && npm run snapshot -- --nothing-live && npm run dev    # the pages
```

The home page shows its drawn phone there. The real one needs a whole release:

```bash
flutter build web --release
flutter build web --release -t lib/main_phone.dart -o build/phone
(cd site && npm run build)
dart run tool/assemble_site.dart --games build/web --phone build/phone --html site/dist --snapshot site/snapshot.json --output build/release --commit "$(git rev-parse HEAD)"
(cd site && npm run test:phone)    # uses it in Chrome
```

The game's sounds are CC0 recordings, credited in
[CREDITS.md](assets/audio/neon_protocol/CREDITS.md). To download and cut them again (needs
ffmpeg):

```bash
tool/fetch_game_audio.sh
```

Its pixel font is drawn in a script too. After changing a letter, rebuild the font file:

```bash
dart run tool/generate_bunk_font.dart
```

Its characters are walk sheets drawn in Claude Design, one PNG for each side a
character is seen from: `<name>_<front|front_diag|side|back_diag|back>.png` in
`assets/images/neon_protocol/`.

The player's crouching and crawling sheets, `rice_crouch_*.png` and
`rice_crawl_*.png`, are drawn by a script that poses the same jointed figure. After changing a pose, draw them again (needs Chrome):

```bash
dart run tool/generate_player_sheets.dart
```

## Contributing — blog contributions are *very* welcome 🎉

If you've ever wanted to contribute to an open-source project, **the blog is the perfect
place to start.** I'd genuinely love your help here — whether it's a typo fix, better
Markdown rendering, nicer typography, dark-mode polish, accessibility, code-block
themes… all of it.

The blog code lives under:

- `site/src/pages/blog.astro` — the blog index
- `site/src/pages/blog/[slug].astro` — the post, with `site/src/lib/markdown.ts`

```bash
cd site && npm install
npm run snapshot -- --nothing-live   # reads the published posts
npm run dev
```

`npm test` checks the parts. After `npm run build`, `npm run test:pages` checks every page and
`npm run test:browser` looks at them in Chrome, where nothing can reach the real Firebase.
`npm run test:odd-posts` does all of that with posts that are written oddly, and leaves those
in `snapshot.json`.

**How to jump in:**

1. Open an issue (or just a draft PR) — even half-formed ideas are great.
2. Don't stress about matching the style perfectly. We'll iterate together in the PR.
3. First-time contributors especially welcome — happy to walk through the
   code with you.

For non-blog parts of the site, please open an issue first so we can chat before you
put real time in.

## License

Personal portfolio. Read it, learn from it, borrow patterns — just please don't
redeploy it as-is under your own name.

---

<div align="center">

Built by [Aabhash Rai](https://aabhashrai.com)

</div>
