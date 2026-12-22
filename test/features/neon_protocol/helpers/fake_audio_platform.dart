import 'dart:io';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';

/// Stands in for the audio plugin's native side and counts its players.
class FakeAudioPlatform {
  FakeAudioPlatform() {
    _messenger
      ..setMockMethodCallHandler(_global, (_) async => null)
      ..setMockStreamHandler(_globalEvents, _silentStream)
      ..setMockMethodCallHandler(_players, _onCall);
    addTearDown(FlameAudio.audioCache.loadedFiles.clear);
  }

  static const _global = MethodChannel('xyz.luan/audioplayers.global');
  static const _globalEvents = EventChannel(
    'xyz.luan/audioplayers.global/events',
  );
  static const _players = MethodChannel('xyz.luan/audioplayers');
  static final _silentStream = MockStreamHandler.inline(onListen: (_, _) {});

  final TestDefaultBinaryMessenger _messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final Map<String, MockStreamHandlerEventSink> _events = {};
  final List<String> _awaitingData = [];

  /// Neither released nor given up.
  final Set<String> livePlayers = {};
  final List<String> calls = [];
  bool refusesToPlay = false;
  bool isSlow = false;

  /// Leaves nothing to download.
  void provideFiles() {
    for (final sound in GameSound.values) {
      final file = 'neon_protocol/${sound.file}';
      FlameAudio.audioCache.loadedFiles[file] = File(
        'assets/audio/$file',
      ).absolute.uri;
    }
  }

  int count(String method) => calls.where((call) => call == method).length;

  void deliverData() {
    _awaitingData
      ..forEach(_announceData)
      ..clear();
  }

  void finishSounds() {
    for (final events in _events.values) {
      events.success({'event': 'audio.onComplete'});
    }
  }

  Future<Object?> _onCall(MethodCall call) async {
    final id = (call.arguments as Map<Object?, Object?>)['playerId']! as String;
    calls.add(call.method);
    switch (call.method) {
      case 'create':
        livePlayers.add(id);
        _messenger.setMockStreamHandler(
          EventChannel('xyz.luan/audioplayers/events/$id'),
          MockStreamHandler.inline(
            onListen: (_, events) => _events[id] = events,
          ),
        );
      case 'dispose':
        livePlayers.remove(id);
        _events.remove(id);
      case 'setSourceUrl':
        isSlow ? _awaitingData.add(id) : _announceData(id);
      case 'resume' when refusesToPlay:
        throw PlatformException(code: 'NotAllowedError');
    }
    return null;
  }

  void _announceData(String id) =>
      _events[id]?.success({'event': 'audio.onPrepared', 'value': true});
}
