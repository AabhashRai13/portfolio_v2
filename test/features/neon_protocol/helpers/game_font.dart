import 'dart:io';

import 'package:flutter/services.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_text.dart';

/// Tests otherwise measure text in a font whose letters are all squares,
/// which is half as wide again as the game's own.
Future<void> loadGameFont() async {
  final font = File('assets/fonts/BunkPixel.ttf').readAsBytesSync();
  final loader = FontLoader(GameText.family)
    ..addFont(Future.value(ByteData.sublistView(font)));
  await loader.load();
}
