<div align="center">

# Aabhash Rai — Portfolio

**My personal site: HTML pages written by Astro, with Flutter for what moves.**

[![Astro](https://img.shields.io/badge/Astro-7-BC52EE?logo=astro&logoColor=white)](https://astro.build)
[![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-backed-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![Live](https://img.shields.io/badge/live-aabhashrai.com-1f6feb)](https://aabhashrai.com)

[**Visit the live site →**](https://aabhashrai.com)

</div>

---

## How it fits together

| Part | What it does | Where |
| --- | --- | --- |
| **The pages** | Home, Work, Services, About, Contact, Newsletter and the blog, as plain HTML | `site/` (Astro, TypeScript) |
| **The phone** | The phone you can pick up on the home page | `lib/main_phone.dart` (Flutter) |
| **Bunk** | A stealth game about sneaking out of school, in the phone's Games folder and at [`/game/bunk`](https://aabhashrai.com/game/bunk) | `lib/main.dart` (Flutter, Flame) |
| **The backend** | Posts, comments, likes and views in Firestore, and a function for newsletter sign-ups | `functions/`, `firestore.rules` |

A deploy builds the pages, the phone and the game separately and puts them together into one
release. The pages work without Flutter, and without JavaScript apart from the forms and
comments. The reasons are in [Architecture decisions](docs/architecture_decisions.md).

## Folder structure

```
site/                    # The HTML pages
├── src/
│   ├── pages/           # One small file for each address
│   ├── features/        # What each part of the site needs, in one folder
│   │   ├── home/        #   the first screen, and phone/ which brings in Flutter
│   │   ├── story/       #   the stage that Work and Services share
│   │   ├── work/
│   │   ├── services/
│   │   ├── about/
│   │   ├── blog/        #   the list, article/ and readers/ (comments, likes, views)
│   │   ├── contact/
│   │   └── newsletter/
│   ├── shared/          # Layout, forms, analytics, and pieces several pages use
│   └── assets/          # Fonts and pictures
├── tools/               # Reads the posts from Firestore before a build
└── test/

lib/                     # The Flutter code
├── app/                 # Routing, dependencies and the game's root widget
├── constants/           # Colours, breakpoints, social links
├── core/                # Command<T>, theme, services
├── phone/               # The phone, and what it tells the page around it
└── features/
    ├── landing/         # The phone's tiles, and how it moves
    ├── contact/         # The contact form inside the phone
    └── bunk/            # data / domain / presentation

shared/                  # Colours and contact details, for the pages and the app
tool/                    # Assembles, uploads and checks a release; draws the game's art
web/                     # Server rules, icons and guides for crawlers
functions/               # The newsletter sign-up
```

To change the apps on Work, edit `site/src/features/work/apps.ts`. For Services, edit
`site/src/features/services/services.ts`.

## Run it locally

You need [Node](https://nodejs.org) 24 and [Flutter](https://flutter.dev) 3.47.7.

**The pages:**

```bash
cd site
npm install
npm run snapshot -- --nothing-live   # reads the published posts
npm run dev
```

**The game:**

```bash
echo "const String firebaseAppCheckWebSiteKey = '';" > lib/keys.dart   # the real key is only in CI
flutter pub get
flutter run -d chrome
```

Chrome opens on "Page Not Found", because the app has no home page. Add `/game/bunk` to the
address.

**The whole site**, with the real phone on the home page. It ends up in `build/release`:

```bash
flutter build web --release
flutter build web --release -t lib/main_phone.dart -o build/phone
(cd site && npm run build)
dart run tool/assemble_site.dart --games build/web --phone build/phone \
  --html site/dist --snapshot site/snapshot.json \
  --output build/release --commit "$(git rev-parse HEAD)"
```

A copy that does not run on `aabhashrai.com` records no visits, likes or comments and sends no
mail, so nothing you try locally touches real data.

## Test it

| Command | What it checks |
| --- | --- |
| `flutter test` | The phone, the game, and the release and deploy tools |
| `npm test` | The parts of the pages: posts, Markdown, pictures, colours, swipes |
| `npm run check` | The types |
| `npm run test:pages` | Every finished page: links, titles, structured data, headings |
| `npm run test:browser` | The pages in Chrome, with stand-ins for Firebase |
| `npm run test:phone` | The real phone in Chrome |
| `npm run test:odd-posts` | The pages again, with oddly written posts. It replaces `snapshot.json` |

Run the `npm` ones in `site/`. `test:pages` and `test:browser` look at the last `npm run build`,
and `test:phone` at the last whole site. Every pull request runs all of them.

## Release it

1. Open a pull request into `development`. The checks run there.
2. Merge `development` into `main`. That deploys to Hostinger, and then compares every file on
   the live site with what was sent.

**A new or changed post** needs no release. A daily check deploys when the published posts have
changed. To publish at once, run **Deploy the live site** from the Actions tab.

**To take a post down**, unpublish it and run the same workflow with its slug in `removed_posts`.

**To go back**, run it with `rollback_to` set to a release id. The last five are on the
`site-releases` pre-release.

The function and the Firestore rules are not part of a deploy. After changing them, run
`firebase deploy --only functions` or `firebase deploy --only firestore`.

## The game's art and sound

The sounds are CC0 recordings, credited in [CREDITS.md](assets/audio/bunk/CREDITS.md). The
characters are walk sheets drawn in Claude Design, one PNG for each side a character is seen
from: `<name>_<front|front_diag|side|back_diag|back>.png` in `assets/images/bunk/`. Scripts make
the rest:

| Command | What it makes |
| --- | --- |
| `tool/fetch_game_audio.sh` | Downloads and cuts the sounds. Needs ffmpeg |
| `dart run tool/generate_bunk_font.dart` | The pixel font |
| `dart run tool/generate_player_sheets.dart` | The player's crouching and crawling sheets. Needs Chrome |

## Contributing

**The blog is the best place to start**, whether it's a typo, better Markdown, nicer typography,
dark mode or accessibility. Its code is in `site/src/features/blog/`.

1. Open an issue or a draft pull request into `development`. Half-formed ideas are welcome.
2. Don't worry about matching the style perfectly. We'll work it out in the pull request.
3. If it's your first contribution, I'm happy to walk you through the code.

For anything else, please open an issue first so we can talk before you put real time in.

## License

Personal portfolio. Read it, learn from it, borrow patterns. Just please don't redeploy it as-is
under your own name.

---

<div align="center">

Built by [Aabhash Rai](https://aabhashrai.com)

</div>
