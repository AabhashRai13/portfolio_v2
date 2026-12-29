---
name: Public IDPoor
title: Public IDPoor, a social support app in Cambodia
description: How I built a Flutter app on my own for Cambodia's Ministry of Planning, so households can ask for an IDPoor interview and check their Equity Card.
lead: Cambodian households had to visit a local office to ask for an IDPoor interview or check their Equity Card. I built the app that lets them do it from a phone.
poster: ../../../../assets/projects/idpoor_poster.jpg
posterAlt: Two phones showing the interview request and Equity Card screens in Public IDPoor
role: Solo mobile developer, built from scratch
platforms: Mobile app in Flutter
stack: [Flutter, Dart, BLoC, Clean architecture]
service: { label: Flutter development, route: /services/flutter-development }
order: 3
---

## The problem

IDPoor is how Cambodia identifies households that qualify for social support. Asking for an interview, or checking whether an Equity Card was valid, meant a trip to a local office.

## What I built

The app was made for Cambodia's Ministry of Planning. In it, people can:

- ask for an IDPoor interview;
- send an objection or feedback;
- scan an ID card;
- check an Equity Card.

## How it is put together

I started from an empty project and built every screen myself. The code follows clean architecture: screens, rules and data are kept apart, with BLoC managing what each screen shows.
