# Architecture decisions

The choices that shape this codebase, and why they were made.

## Feature-first Clean Architecture

Each feature owns its `data`, `domain` and `presentation` folders. Domain is pure
Dart, and presentation never talks to Firestore directly. A backend can change
without touching a screen, and controllers can be tested without Firebase.

## `Command<T>` instead of a state management package

Async actions are a small `ChangeNotifier` that exposes `data`, `isLoading` and
`error`, and views bind to it with `ListenableBuilder`. The site is mostly content,
so a larger framework would add more boilerplate than it saves.

## `get_it` only at the edges

Dependencies are passed through constructors. The service locator is read where the
app is put together, mainly the router. Controllers are registered as factories, so
a form never keeps old text between visits.

## Errors are values above the data layer

Firestore and newsletter calls return `Either<Failure, T>`. Exceptions are mapped to
typed failures in the data layer, and one function turns a failure into the message
a reader sees.

## A landing hub with one route per page

The first version was a single long page that stacked a video, blur effects and a
game on one scroll surface, and it stuttered. Each heavy piece now lives on its own
route and exists only while that page is open.

## Project data lives in the code

Projects change a few times a year, and every merge already deploys. Firestore would
add loading and error states for no benefit. `ProjectsRepository` keeps a later move
cheap.

## The newsletter key stays on the server

Sign-ups go through a Cloud Function, so the Buttondown key never ships in the web
bundle. The function only accepts calls that pass App Check.

## Blog posts are split into sections before rendering

The table of contents scrolls to a `GlobalKey` on each section. Those keys once sat
inside the Markdown package's own widgets, which it rebuilds when the theme changes,
so the links stopped working. Keys now sit only on widgets this project owns.

## Path URLs on Hostinger

Pages use clean paths such as `/blog/my-post`, so `web/.htaccess` sends unknown paths
to `index.html`. Deploys mirror the build and delete everything else on the server,
except `blog-media/`, where blog images are uploaded by hand.
