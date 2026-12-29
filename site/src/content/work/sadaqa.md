---
name: Sadaqa
title: Sadaqa, a donation and ticketing app
description: How I built a Sydney charity's donation and event ticketing app in Flutter, from the first build to both stores, with Stripe, Apple Pay and Google Pay.
lead: A Sydney charity could only take donations and sell event tickets through its website. I joined as the founding mobile engineer and built its iOS and Android app.
poster: ../../../../assets/projects/sadaqa_poster.jpg
posterAlt: Two phones showing donation appeals and the Quick Donate form in the Sadaqa app
role: Founding mobile engineer, from the first build to release
platforms: iOS and Android
stack: [Flutter, Dart, BLoC, GoRouter, Stripe, Apple Pay, Google Pay, Firebase]
links:
  - { label: See it on the App Store, address: 'https://apps.apple.com/us/app/sadaqa/id6474403245' }
  - { label: Get it on Google Play, address: 'https://play.google.com/store/apps/details?id=org.sadaqa.sadaqa' }
service: { label: Flutter development, route: /services/flutter-development }
order: 2
---

## The problem

The charity's donations and event tickets both went through its website. It had no app.

## What I built

- Donations with Stripe, Apple Pay and Google Pay.
- Event ticket booking in real time.
- Push notifications through Firebase Messaging.
- Crash reports and live alerts through Crashlytics.

## How it is put together

It is one Flutter codebase for iOS and Android, built from an early stage of the product with BLoC. Ticket booking uses GoRouter and follows clean architecture, which keeps screens, business rules and data in separate layers.

## What changed

60% of donations moved from the website to the app. Ticket sales had a target of 10,000, and between 13,000 and 14,000 were sold. Real-time booking raised ticket sales by 30 to 40%.

Live alerts and monitoring cut critical issues by 20%.
