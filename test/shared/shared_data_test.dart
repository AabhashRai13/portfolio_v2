import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/app/app.dart';
import 'package:my_portfolio/constants/sns_links.dart';
import 'package:my_portfolio/core/resources/styles/blog_palette.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/features/about/data/about_content.dart';
import 'package:my_portfolio/features/projects/data/static_project_summaries.dart';
import 'package:my_portfolio/firebase_options.dart';

Map<String, dynamic> _shared(String name) =>
    jsonDecode(File('shared/$name.json').readAsStringSync())
        as Map<String, dynamic>;

Map<String, dynamic> _palette(String name) =>
    _shared('palettes')[name] as Map<String, dynamic>;

/// The HTML pages take these from `shared/`, and the app still has its own.
void main() {
  test('the app and the HTML pages use the same colours', () {
    final home = _palette('home');
    final blog = _palette('blog');
    expect(_css(_homeColours(HomePalette.light)), home['light']);
    expect(_css(_homeColours(HomePalette.dark)), home['dark']);
    expect(_css(_blogColours(BlogPalette.light)), blog['light']);
    expect(_css(_blogColours(BlogPalette.dark)), blog['dark']);
  });

  test('the app and the HTML pages give the same contact details', () {
    final site = _shared('site');
    expect(SnsLinks.email, site['email']);
    expect(SnsLinks.resume, site['resume']);
    expect(site['profiles'], {
      'github': SnsLinks.github,
      'linkedin': SnsLinks.linkedIn,
      'instagram': SnsLinks.instagram,
    });
  });

  test('the app and the HTML pages describe the same way of working', () {
    expect(_shared('how_i_work')['steps'], [
      for (final (:title, :body) in howIWork) {'title': title, 'body': body},
    ]);
  });

  test('the home page introduces itself as the HTML pages do', () {
    final site = _shared('site');
    final home = File('web/index.html').readAsStringSync();
    final title = '${site['title']}';
    expect(PortfolioApp.title, title);
    expect(home, contains('<title>${title.replaceAll('&', '&amp;')}</title>'));
    expect(home, contains('"jobTitle": "${site['jobTitle']}"'));
    expect(
      '${site['description']}'.allMatches(home),
      hasLength(4),
      reason: 'description, sharing card, structured data and plain text',
    );
  });

  test('every featured project has its case study', () {
    for (final project in featuredProjects) {
      final name = project.caseStudy.replaceFirst('/work/', '');
      final page = File('site/src/content/work/$name.md').readAsStringSync();
      expect(page, contains('name: ${project.title}'), reason: name);
    }
  });

  test('the app and the HTML pages use the same Firebase project', () {
    final options = DefaultFirebaseOptions.web;
    expect(_shared('site')['firebase'], {
      'apiKey': options.apiKey,
      'appId': options.appId,
      'messagingSenderId': options.messagingSenderId,
      'projectId': options.projectId,
      'authDomain': options.authDomain,
      'storageBucket': options.storageBucket,
    });
  });
}

Map<String, Object> _css(Map<String, Object> colours) => {
  for (final MapEntry(key: name, value: colour) in colours.entries)
    name: colour is List<Color>
        ? colour.map(_hex).toList()
        : _hex(colour as Color),
};

/// CSS puts the opacity last, and leaves it out of a solid colour.
String _hex(Color colour) {
  final digits = colour.toARGB32().toRadixString(16).padLeft(8, '0');
  final opacity = digits.substring(0, 2);
  return '#${digits.substring(2)}${opacity == 'ff' ? '' : opacity}'
      .toUpperCase();
}

Map<String, Object> _homeColours(HomePalette palette) => {
  'heroGradient': palette.heroGradient,
  'sectionBackground': palette.sectionBackground,
  'surfaceCard': palette.surfaceCard,
  'surfaceMuted': palette.surfaceMuted,
  'glassFill': palette.glassFill,
  'glassBorder': palette.glassBorder,
  'glassHighlightStrong': palette.glassHighlightStrong,
  'glassHighlightSoft': palette.glassHighlightSoft,
  'textStrong': palette.textStrong,
  'textSecondary': palette.textSecondary,
  'onAccent': palette.onAccent,
  'primaryAccent': palette.primaryAccent,
  'secondaryAccent': palette.secondaryAccent,
  'accentGradient': palette.accentGradient,
  'nameGradient': palette.nameGradient,
  'shadowColor': palette.shadowColor,
  'taglineText': palette.taglineText,
  'linkActive': palette.linkActive,
  'mediaForeground': palette.mediaForeground,
  'stageGlow': palette.stageGlow,
};

Map<String, Object> _blogColours(BlogPalette palette) => {
  'pageGradient': palette.pageGradient,
  'surfaceElevated': palette.surfaceElevated,
  'surfaceSubtle': palette.surfaceSubtle,
  'borderSoft': palette.borderSoft,
  'dividerSoft': palette.dividerSoft,
  'textStrong': palette.textStrong,
  'textSecondary': palette.textSecondary,
  'textMuted': palette.textMuted,
  'metaAccent': palette.metaAccent,
  'tagChipBackground': palette.tagChipBackground,
  'tagChipForeground': palette.tagChipForeground,
  'tagChipBorder': palette.tagChipBorder,
  'headerGradient': palette.headerGradient,
  'engagementGradient': palette.engagementGradient,
  'codeBlockGradient': palette.codeBlockGradient,
  'codeBlockBorder': palette.codeBlockBorder,
  'codeInlineColor': palette.codeInlineColor,
  'serifBodyColor': palette.serifBodyColor,
  'serifMutedColor': palette.serifMutedColor,
  'shadowColor': palette.shadowColor,
};
