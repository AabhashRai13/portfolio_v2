@TestOn('browser')
library;

import 'dart:ui_web' as ui_web;

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_audio.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/sound_address_web.dart';

const _appFolder = '/app/0123456789ab/';

void main() {
  test('a sound lies in the folder of the app, not at the site root', () {
    expect(
      soundAddress('door.wav', ui_web.AssetManager(assetBase: _appFolder)),
      '${Uri.base.origin}${_appFolder}assets/assets/audio/neon_protocol/door.wav',
    );
  });

  test('the game asks for every sound at that address', () async {
    final usualCache = FlameAudio.audioCache;
    addTearDown(() => FlameAudio.audioCache = usualCache);
    final cache = _CacheWithoutFiles();
    FlameAudio.audioCache = cache;

    final player = FlameSoundPlayer();
    for (final sound in GameSound.values) {
      await expectLater(player.load(sound), throwsStateError);
    }
    expect(cache.askedFor, [
      for (final sound in GameSound.values) ...sound.files.map(soundAddress),
    ]);
  });
}

class _CacheWithoutFiles extends AudioCache {
  final List<String> askedFor = [];

  @override
  Future<Uri> load(String fileName) async {
    askedFor.add(fileName);
    throw StateError('No files here');
  }
}
