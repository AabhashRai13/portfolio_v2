import 'dart:convert';
import 'dart:io';

import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/neon_protocol_game.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_game_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/game_load_status.dart';

import '../../../helpers/site_test_harness.dart';
import '../helpers/fake_sound_player.dart';
import '../helpers/loaded_game.dart';
import '../helpers/served_assets.dart';
import '../helpers/test_levels.dart';
import '../helpers/test_session.dart';

void main() {
  Future<NeonProtocolController> show(
    WidgetTester tester, {
    NeonProtocolController? controller,
    FakeSoundPlayer? soundPlayer,
  }) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: NeonProtocolGameView(
          controller: controller,
          soundPlayer: soundPlayer ?? FakeSoundPlayer(),
        ),
      ),
    );
    final host = tester.widget<GameWidget<NeonProtocolGame>>(
      find.byType(GameWidget<NeonProtocolGame>),
    );
    return host.game!.controller;
  }

  void listenBriefly(NeonProtocolController controller) {
    void ignore() {}
    controller
      ..addListener(ignore)
      ..removeListener(ignore);
  }

  testWidgets('the game opens on its menu', (tester) async {
    await registerSiteFakes();
    final controller = await show(tester);
    expect(controller.screen, GameScreen.mainMenu);

    await tester.pumpWidget(const SizedBox());
    expect(() => listenBriefly(controller), throwsFlutterError);
  });

  testWidgets('shows progress until its art is ready', (tester) async {
    final controller = sessionOf([quickLevel]);
    addTearDown(controller.dispose);
    await show(tester, controller: controller);
    expect(find.byType(GameLoadProgress), findsOneWidget);
    expect(find.text('Play'), findsNothing);

    await letGameLoad(tester);
    expect(find.byType(GameLoadProgress), findsNothing);
    expect(find.text('Play'), findsOneWidget);
  });

  testWidgets('art that cannot load offers a reload', (tester) async {
    serveAssets(missing: (asset) => asset.endsWith('stub_front.png'));
    final controller = sessionOf([quickLevel]);
    addTearDown(controller.dispose);
    await show(tester, controller: controller);
    for (
      var i = 0;
      i < 200 && find.byType(GameLoadFailure).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(tester.takeException(), isFlutterError);
    expect(find.text('The game could not load.'), findsOneWidget);
    expect(find.text('Reload page'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    expect(tester.takeException(), isNull);
  });

  group('off the playing screen', () {
    late NeonProtocolController controller;

    setUp(() => controller = sessionOf([levelOf(openField)]));

    tearDown(() => controller.dispose());

    Future<NeonProtocolGame> openOnMenu(WidgetTester tester) async {
      await show(tester, controller: controller);
      await letGameLoad(tester);
      return tester
          .widget<GameWidget<NeonProtocolGame>>(
            find.byType(GameWidget<NeonProtocolGame>),
          )
          .game!;
    }

    RenderBox canvasOf(WidgetTester tester) => tester.renderObject(
      find.descendant(
        of: find.byType(GameWidget<NeonProtocolGame>),
        matching: find.byWidgetPredicate(
          (widget) => widget is LeafRenderObjectWidget,
        ),
      ),
    );

    testWidgets('the loop rests, and runs again for play', (tester) async {
      final game = await openOnMenu(tester);
      expect(game.paused, isTrue);

      controller.startNewGame();
      expect(game.paused, isFalse);
      controller.pause();
      expect(game.paused, isTrue);
      controller.resume();
      expect(game.paused, isFalse);
      loseLevel(controller);
      expect(game.paused, isTrue);
    });

    testWidgets('the level behind the menu is drawn all the same', (
      tester,
    ) async {
      await openOnMenu(tester);
      final canvas = canvasOf(tester);
      final colours = await tester.runAsync(() async {
        final image = await (canvas.debugLayer! as OffsetLayer).toImage(
          canvas.paintBounds,
        );
        final bytes = await image.toByteData();
        image.dispose();
        return bytes!.buffer.asUint32List().toSet();
      });
      expect(colours!.length, greaterThan(10));
    });

    testWidgets('a still screen is drawn again only when something changes', (
      tester,
    ) async {
      final game = await openOnMenu(tester);
      final canvas = canvasOf(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(canvas.debugNeedsPaint, isFalse);

      game.input.toggleMinimap();
      expect(canvas.debugNeedsPaint, isTrue);
      await tester.pump();
      expect(canvas.debugNeedsPaint, isFalse);

      controller
        ..open(GameScreen.settings)
        ..updateSettings(const GameSettings(fieldOfView: 90));
      expect(canvas.debugNeedsPaint, isTrue);
    });
  });

  testWidgets('a controller from outside is left for its owner', (
    tester,
  ) async {
    final controller = sessionOf([quickLevel]);
    addTearDown(controller.dispose);
    expect(await show(tester, controller: controller), same(controller));

    await tester.pumpWidget(const SizedBox());
    listenBriefly(controller);
  });

  testWidgets('a picture that fails to download offers a reload', (
    tester,
  ) async {
    _withholdAsset(tester, endingIn: 'slink_side.png');
    final controller = sessionOf([quickLevel]);
    addTearDown(controller.dispose);
    await show(tester, controller: controller);
    final failure = find.text('The game could not load.');
    for (var i = 0; i < 200 && failure.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(failure, findsOneWidget);
    expect(find.text('Reload page'), findsOneWidget);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(tester.takeException(), isFlutterError);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    expect(tester.takeException(), isNull);
  });

  group('sound', () {
    late NeonProtocolController controller;
    late FakeSoundPlayer sounds;

    setUp(() {
      controller = sessionOf([levelOf(openField)]);
      sounds = FakeSoundPlayer();
    });

    tearDown(() => controller.dispose());

    Future<void> open(WidgetTester tester) async {
      await show(tester, controller: controller, soundPlayer: sounds);
      await letGameLoad(tester);
      await tester.pump();
    }

    Future<void> play(WidgetTester tester) async {
      await tester.tap(find.text('Play'));
      await tester.pump();
    }

    testWidgets('loads on Play, not before', (tester) async {
      await open(tester);
      controller
        ..open(GameScreen.settings)
        ..updateSettings(const GameSettings(volume: 0.5))
        ..back();
      await tester.pump();
      expect(sounds.loads, isEmpty);

      await play(tester);
      expect(sounds.loads, unorderedEquals(GameSound.values));
      expect(sounds.loopVolume, 0.5);
    });

    testWidgets('loads when a key starts play', (tester) async {
      await open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(controller.screen, GameScreen.playing);
      expect(sounds.loads, isNotEmpty);
    });

    testWidgets('the ambience stops with the game', (tester) async {
      await open(tester);
      await play(tester);
      expect(sounds.loopVolume, 0.7);

      controller.pause();
      expect(sounds.loopVolume, isNull);
      controller
        ..open(GameScreen.settings)
        ..updateSettings(const GameSettings(volume: 0.2));
      expect(sounds.loopVolume, isNull);
      controller
        ..back()
        ..resume();
      expect(sounds.loopVolume, 0.2);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      expect(sounds.loopVolume, isNull, reason: 'the tab is hidden');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      controller.resume();
      expect(sounds.loopVolume, 0.2);

      loseLevel(controller);
      expect(sounds.loopVolume, isNull);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('its player goes with the view', (tester) async {
      await open(tester);
      await play(tester);
      await tester.pumpWidget(const SizedBox());
      expect(sounds.disposals, 1);
      expect(sounds.loopVolume, isNull);
    });
  });
}

void _withholdAsset(WidgetTester tester, {required String endingIn}) {
  const channel = 'flutter/assets';
  final messenger = tester.binding.defaultBinaryMessenger
    ..setMockMessageHandler(channel, (message) async {
      final key = utf8.decode(Uint8List.sublistView(message!));
      if (key.endsWith(endingIn)) return null;
      final file = File('build/unit_test_assets/${Uri.decodeFull(key)}');
      return ByteData.sublistView(file.readAsBytesSync());
    });
  addTearDown(() => messenger.setMockMessageHandler(channel, null));
}
