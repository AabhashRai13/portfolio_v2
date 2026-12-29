---
name: Babe, Get This
title: Babe, Get This, an offline-first Android app
description: How I built a native Android shopping list for couples that works without a signal, syncs between two phones, and turns speech into lists.
lead: A shared shopping list for couples. I designed it, built it in Kotlin and Jetpack Compose, and took it to Google Play on my own.
poster: ../../../../assets/projects/babe_get_this_poster.jpg
posterAlt: Two phones showing two shopping lists, Byron Bay Weekend and Sunday Roast, in Babe, Get This
role: Solo developer, from design to release
platforms: Android
stack: [Kotlin, Jetpack Compose, Hilt, Room, Coroutines and Flow, Supabase, Retrofit]
links:
  - { label: Get it on Google Play, address: 'https://play.google.com/store/apps/details?id=com.babegetthis.android' }
  - { label: Read the code on GitHub, address: 'https://github.com/AabhashRai13/Babe-get-this' }
service: { label: Native Android development, route: /services/android-development }
order: 1
---

## The problem

Shopping for two gets messy when the list lives in one person's head or a lost text thread. Two people need the same list on two phones, and it has to work in a shop with no signal.

## What it does

- Keeps several lists, and shares one with a partner through a short code.
- Keeps lists working fully offline, and syncs them when there is a connection.
- Turns speech, such as "two litres of milk, a dozen eggs and bananas", into a named list, with the quantities you mention. This part needs a connection and an account.
- Remembers what you bought, and hints when you may be running out.

## Decisions that shaped it

**The phone's database is the source of truth.** Every screen reads and writes Room. Syncing happens behind it, so adding or ticking an item never waits for a server. The alternative was to load from the server first, and that would have failed in the one place the app has to work: a shop with no signal.

**The server decides which change wins.** When two people edit the same item, the last change to reach the server is kept. The app never compares one phone's clock with another's, because phone clocks are often wrong.

**A lost session does not take your lists away.** If a sign-in expires, the lists stay on screen and stay editable. Only signing out removes them.

**Voice came before a home screen widget.** I had planned a widget for the first version. It helps you read a list, but the harder moment is getting things onto one while your hands are full. So voice went first, and the widget waited.

## A bug worth telling

While testing on a phone and an emulator, I renamed a shared list and every item in it disappeared, on both.

The rename arrived as a changed row, and the app saved it with an "insert or replace". In SQLite, replace means delete and then insert. Deleting the list also deleted its items, because they belong to it.

The fix was one line: update a row that already exists, and insert only a new one. The test that came with it checks that a renamed list keeps its items, so it cannot come back unnoticed.

## Testing and release

Every change has to pass formatting, lint, unit tests and the coverage check before a release is built. The coverage rule covers all code by default, and each exception is listed with its reason. Full journeys, such as creating a list, unlocking it and undoing a delete, run on an emulator. The database rules have tests of their own.

Development, staging and production builds have separate app IDs, so they can sit side by side on one phone. I took the app through Google Play's review to a public release.
