import 'dart:async';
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
    AudioLogger.logLevel = AudioLogLevel.none;
    addTearDown(() => AudioLogger.logLevel = AudioLogLevel.error);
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
  final List<Completer<void>> _pendingStarts = [];

  /// Neither released nor given up.
  final Set<String> livePlayers = {};
  final List<String> calls = [];

  /// The players started, in order.
  final List<String> starts = [];

  /// The last volume of each player.
  final Map<String, double> volumes = {};
  final Map<String, double> balances = {};

  /// Answers with something that is no sound to loads after this many.
  int? soundLoads;
  bool refusesToPlay = false;
  bool refusesBalance = false;
  bool isSlow = false;

  /// As in Safari, for a player started without a press.
  bool neverStarts = false;

  /// Leaves nothing to download.
  void provideFiles() {
    for (final sound in GameSound.values) {
      for (final take in sound.files) {
        final file = 'neon_protocol/$take';
        FlameAudio.audioCache.loadedFiles[file] = File(
          'assets/audio/$file',
        ).absolute.uri;
      }
    }
  }

  void withdrawFiles() => FlameAudio.audioCache.loadedFiles.clear();

  int count(String method) => calls.where((call) => call == method).length;

  void deliverData() {
    _awaitingData
      ..forEach(_announceData)
      ..clear();
  }

  void letPendingStartsGo() {
    for (final start in _pendingStarts) {
      start.complete();
    }
    _pendingStarts.clear();
  }

  Future<Object?> _onCall(MethodCall call) async {
    final arguments = call.arguments as Map<Object?, Object?>;
    final id = arguments['playerId']! as String;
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
        _answerLoad(id);
      case 'setVolume':
        volumes[id] = arguments['volume']! as double;
      case 'setBalance':
        if (refusesBalance) throw PlatformException(code: 'NotSupportedError');
        balances[id] = arguments['balance']! as double;
      case 'resume':
        await _start(id);
    }
    return null;
  }

  void _answerLoad(String id) {
    if (count('setSourceUrl') > (soundLoads ?? double.infinity)) {
      _events[id]!.error(code: 'WebAudioError');
    } else if (isSlow) {
      _awaitingData.add(id);
    } else {
      _announceData(id);
    }
  }

  Future<void> _start(String id) async {
    starts.add(id);
    if (refusesToPlay) throw PlatformException(code: 'NotAllowedError');
    if (!neverStarts) return;
    final start = Completer<void>();
    _pendingStarts.add(start);
    await start.future;
  }

  void _announceData(String id) =>
      _events[id]?.success({'event': 'audio.onPrepared', 'value': true});
}
