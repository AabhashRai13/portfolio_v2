import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';

void main() {
  test('lerp and copyWith carry the link colour', () {
    final mid = HomePalette.light.lerp(HomePalette.dark, 0.5);
    expect(
      mid.linkActive,
      Color.lerp(
        HomePalette.light.linkActive,
        HomePalette.dark.linkActive,
        0.5,
      ),
    );

    final copy = HomePalette.light.copyWith(
      linkActive: const Color(0xFF000000),
    );
    expect(copy.linkActive, const Color(0xFF000000));
    expect(copy.textStrong, HomePalette.light.textStrong);
  });

  test('link hover/focus colour is a darker rose in light, coral in dark', () {
    expect(HomePalette.light.linkActive, const Color(0xFF9E4F52));
    expect(HomePalette.dark.linkActive, const Color(0xFFE6A4A4));
  });

  test('media foreground is white in both light and dark', () {
    expect(HomePalette.light.mediaForeground, const Color(0xFFFFFFFF));
    expect(HomePalette.dark.mediaForeground, const Color(0xFFFFFFFF));
  });
}
