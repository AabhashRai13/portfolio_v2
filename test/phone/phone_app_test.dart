import 'dart:ui' show ViewFocusDirection, ViewFocusEvent, ViewFocusState;

import 'package:flutter/gestures.dart'
    show PointerDeviceKind, PointerScrollEvent;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart'
    show SemanticsAction, SemanticsActionEvent;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/features/contact/domain/models/contact_message.dart';
import 'package:my_portfolio/features/contact/presentation/views/contact_section_view.dart';
import 'package:my_portfolio/features/landing/domain/models/home_tile.dart';
import 'package:my_portfolio/features/landing/domain/models/phone_game.dart';
import 'package:my_portfolio/features/landing/presentation/controllers/landing_grid_view_model.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_folder_glass.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_folder_icon.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_game_icon.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_game_link.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_games_folder.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_phone.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_tile.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_widget_grid.dart';
import 'package:my_portfolio/phone/phone_app.dart';
import 'package:my_portfolio/phone/phone_host.dart';
import 'package:url_launcher/link.dart';

import '../helpers/site_test_harness.dart';

/// Stands in for the HTML page around the phone.
class FakeHost implements PhoneHost {
  @override
  final ValueNotifier<PhoneSetting> setting = ValueNotifier(_setting());
  final List<ContactMessage> sent = [];
  final List<String> opened = [];
  bool isForward = false;
  bool isDrawn = false;

  @override
  Future<void> send(ContactMessage message) async => sent.add(message);

  @override
  void open(String route) => opened.add(route);

  @override
  void openOutside(String url) => opened.add(url);

  @override
  void showForward({required bool isForward}) => this.isForward = isForward;

  @override
  void showDrawn() => isDrawn = true;
}

/// Loses every picture on its way.
class BundleWithoutPictures extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => key.startsWith('assets/images/')
      ? Future.error(FlutterError('$key is lost'))
      : rootBundle.load(key);
}

PhoneSetting _setting({
  bool isDark = false,
  bool isInView = true,
  double scale = 1,
}) => PhoneSetting(
  isDark: isDark,
  isInView: isInView,
  corner: const Offset(570, 160),
  scale: scale,
);

double _contrast(Color one, Color other) {
  final [darker, lighter] = [
    one.computeLuminance(),
    other.computeLuminance(),
  ]..sort();
  return (lighter + 0.05) / (darker + 0.05);
}

Future<FakeHost> showPhone(WidgetTester tester, {double scale = 1}) async {
  setViewSize(tester, const Size(1440, 900));
  final host = FakeHost()..setting.value = _setting(scale: scale);
  await tester.pumpWidget(PhoneApp(host: host));
  await tester.pump();
  return host;
}

void focusTile(WidgetTester tester, HomeTile tile) =>
    tester.binding.performSemanticsAction(
      SemanticsActionEvent(
        type: SemanticsAction.focus,
        nodeId: tester
            .getSemantics(find.bySemanticsLabel('Open ${tile.label}'))
            .id,
        viewId: tester.view.viewId,
      ),
    );

BuildContext inFocus() => FocusManager.instance.primaryFocus!.context!;

HomeTile? tileInFocus() =>
    inFocus().findAncestorWidgetOfExactType<LandingTile>()?.tile;

Color tileColor(WidgetTester tester, HomeTile tile) => tester
    .widget<Material>(
      find.descendant(
        of: find.byKey(LandingWidgetGrid.keyFor(tile)),
        matching: find.byType(Material),
      ),
    )
    .color!;

Color glassColor(WidgetTester tester, Finder around) {
  final pane = tester.widget<Container>(
    find
        .descendant(
          of: find.descendant(
            of: around,
            matching: find.byType(LandingFolderGlass),
          ),
          matching: find.byType(Container),
        )
        .first,
  );
  return (pane.decoration! as BoxDecoration).color!;
}

void main() {
  testWidgets('the phone stands where the page puts it', (tester) async {
    await showPhone(tester, scale: 0.8);
    final box = find.byType(FittedBox).first;
    expect(
      tester.getRect(box),
      const Offset(570, 160) & (LandingPhone.size * 0.8),
    );
  });

  group('the drawing of the page', () {
    Iterable<ImageProvider> picturesOnTheScreen(WidgetTester tester) => tester
        .widgetList<Image>(find.byType(Image))
        .map((picture) => picture.image);

    /// They take real time.
    Future<void> waitForPictures(WidgetTester tester) async {
      final context = tester.element(find.byType(LandingPhone));
      await tester.runAsync(
        () => Future.wait([
          for (final picture in picturesOnTheScreen(tester))
            precacheImage(picture, context, onError: (_, _) {}),
        ]),
      );
      await tester.pump();
    }

    testWidgets('stays until the pictures of the phone are there', (
      tester,
    ) async {
      final host = await showPhone(tester);
      expect(host.isDrawn, isFalse);
      await waitForPictures(tester);
      expect(host.isDrawn, isTrue);
    });

    testWidgets('waits for every picture that the screen shows', (
      tester,
    ) async {
      await showPhone(tester);
      expect(
        LandingWidgetGrid.pictures,
        unorderedEquals(picturesOnTheScreen(tester)),
      );
    });

    testWidgets('goes even if a picture is lost', (tester) async {
      final host = FakeHost();
      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: BundleWithoutPictures(),
          child: PhoneApp(host: host),
        ),
      );
      await waitForPictures(tester);
      expect(host.isDrawn, isTrue);
      tester.takeException();
    });
  });

  testWidgets('the phone changes theme with the page', (tester) async {
    final host = await showPhone(tester);
    HomePalette palette() =>
        Theme.of(tester.element(find.byType(LandingPhone))).homePalette;
    expect(palette().textStrong, HomePalette.light.textStrong);
    host.setting.value = _setting(isDark: true);
    await tester.pump();
    expect(palette().textStrong, HomePalette.dark.textStrong);
  });

  testWidgets('the phone rests once it is out of view', (tester) async {
    final host = await showPhone(tester);
    expect(tester.hasRunningAnimations, isTrue);
    host.setting.value = _setting(isInView: false);
    await tester.pump();
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a tile with a page of its own is a link to it', (tester) async {
    await showPhone(tester);
    final links = tester.widgetList<Link>(find.byType(Link));
    expect(links.map((link) => link.uri!.path), ['/work', '/about', '/blog']);
  });

  testWidgets('each tile is read out once, by what it opens', (tester) async {
    await showPhone(tester);
    for (final tile in HomeTile.values) {
      expect(find.bySemanticsLabel('Open ${tile.label}'), findsOne);
    }
  });

  testWidgets('the small words on every tile can be read, in both themes', (
    tester,
  ) async {
    final host = await showPhone(tester);
    for (final isDark in [false, true]) {
      host.setting.value = _setting(isDark: isDark);
      await tester.pumpAndSettle();
      for (final tile in [
        HomeTile.work,
        HomeTile.writing,
        HomeTile.contact,
      ]) {
        final words = tester.widget<Text>(
          find.text(tile.label.toUpperCase()),
        );
        expect(
          _contrast(words.style!.color!, tileColor(tester, tile)),
          greaterThanOrEqualTo(4.5),
          reason: '${tile.label}, ${isDark ? 'dark' : 'light'}',
        );
      }
    }
  });

  testWidgets('the words shrink less than the phone in a short window', (
    tester,
  ) async {
    await showPhone(tester, scale: 0.5);
    final word = tester.renderObject<RenderBox>(find.text('WORK'));
    final heightOnScreen = word.size.height * 0.5;
    await showPhone(tester, scale: 0.8);
    expect(heightOnScreen, closeTo(word.size.height * 0.8, 1));
  });

  testWidgets('the phone leaves the keyboard focus with the page', (
    tester,
  ) async {
    await showPhone(tester);
    expect(
      FocusManager.instance.primaryFocus,
      isIn([null, FocusManager.instance.rootScope]),
    );
  });

  testWidgets('Enter on a tile opens its page through the page', (
    tester,
  ) async {
    final host = await showPhone(tester);
    final tile = find.byKey(LandingWidgetGrid.keyFor(HomeTile.work));
    FocusScope.of(tester.element(tile)).nextFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(LandingGridViewModel.keyPressHold);
    expect(host.opened, ['/work']);
  });

  testWidgets(
    'phone hover straightens and grows hardware while emphasizing one tile',
    (
      tester,
    ) async {
      final host = await showPhone(tester);

      Rect visibleBounds(Finder finder) {
        final box = tester.renderObject<RenderBox>(finder);
        return MatrixUtils.transformRect(
          box.getTransformTo(null),
          Offset.zero & box.size,
        );
      }

      final frame = find
          .descendant(
            of: find.byType(LandingPhone),
            matching: find.byType(SizedBox),
          )
          .first;
      final work = find.byKey(LandingWidgetGrid.keyFor(HomeTile.work));
      final writing = find.byKey(LandingWidgetGrid.keyFor(HomeTile.writing));
      final beforePhone = visibleBounds(frame);
      final frameBox = tester.renderObject<RenderBox>(frame);
      final beforeTopLeft = frameBox.localToGlobal(Offset.zero);
      final beforeTopRight = frameBox.localToGlobal(
        Offset(frameBox.size.width, 0),
      );
      expect((beforeTopLeft.dy - beforeTopRight.dy).abs(), greaterThan(10));
      final beforeTileRatio =
          visibleBounds(work).width / visibleBounds(writing).width;

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(work));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      final topLeft = frameBox.localToGlobal(Offset.zero);
      final topRight = frameBox.localToGlobal(Offset(frameBox.size.width, 0));
      final bottomLeft = frameBox.localToGlobal(
        Offset(0, frameBox.size.height),
      );
      final bottomRight = frameBox.localToGlobal(
        frameBox.size.bottomRight(Offset.zero),
      );
      expect(topLeft.dy, closeTo(topRight.dy, 0.1));
      expect(bottomLeft.dy, closeTo(bottomRight.dy, 0.1));
      expect(topLeft.dx, closeTo(bottomLeft.dx, 0.1));
      expect(topRight.dx, closeTo(bottomRight.dx, 0.1));
      expect(
        (topRight - topLeft).distance,
        greaterThan((beforeTopRight - beforeTopLeft).distance * 1.15),
      );
      expect(host.isForward, isTrue);
      expect(
        visibleBounds(work).width / visibleBounds(writing).width,
        greaterThan(beforeTileRatio * 1.08),
      );
      expect(find.text('OPEN →'), findsOneWidget);

      await mouse.moveTo(Offset.zero);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(visibleBounds(frame).width, closeTo(beforePhone.width, 0.1));
      expect(host.isForward, isFalse);
      expect(find.text('OPEN →'), findsNothing);
      await mouse.removePointer();
    },
  );

  testWidgets('the phone follows a drag and springs home', (tester) async {
    await showPhone(tester);

    final phone = find.byKey(LandingPhone.motionKey);
    final gesture = await tester.startGesture(tester.getCenter(phone));
    // The first move wins the pan gesture arena; the second carries the drag.
    await gesture.moveBy(const Offset(24, 6));
    await tester.pump();
    await gesture.moveBy(const Offset(24, 6));
    await tester.pump();
    await gesture.moveBy(const Offset(24, 6));
    await tester.pump();
    expect(
      tester.widget<Transform>(phone).transform.getTranslation().x,
      greaterThan(15),
    );

    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(
      tester.widget<Transform>(phone).transform.getTranslation().x,
      closeTo(0, 2),
    );
  });

  testWidgets('scaled-down phone stays under the pointer while dragged', (
    tester,
  ) async {
    await showPhone(tester, scale: 0.8);

    final screen = find.byKey(LandingWidgetGrid.keyFor(HomeTile.work));
    final before = tester.getCenter(screen);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(LandingPhone.motionKey)),
      kind: PointerDeviceKind.mouse,
    );
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();

    expect(tester.getCenter(screen).dy - before.dy, closeTo(90, 3));
    await gesture.up();
  });

  group('the home screen', () {
    Finder tileOf(HomeTile tile) => find.byKey(LandingWidgetGrid.keyFor(tile));

    /// Where [finder] lies on the phone's screen, whatever the phone's pose.
    Rect onScreen(WidgetTester tester, Finder finder) {
      final box = tester.renderObject<RenderBox>(finder);
      final screen = tester.renderObject<RenderBox>(
        find.byType(LandingWidgetGrid),
      );
      return box.localToGlobal(Offset.zero, ancestor: screen) & box.size;
    }

    double screenHeight(WidgetTester tester) =>
        tester.getSize(find.byType(LandingWidgetGrid)).height;

    /// Turns the wheel over [finder]. Tells whether the page may scroll too.
    Future<bool> wheel(WidgetTester tester, Finder finder, double by) async {
      var pageMayScroll = false;
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: tester.getCenter(finder),
          scrollDelta: Offset(0, by),
          onRespond: ({required allowPlatformDefault}) =>
              pageMayScroll = pageMayScroll || allowPlatformDefault,
        ),
      );
      await tester.pump();
      return pageMayScroll;
    }

    testWidgets('the Games folder lies below the pages, down to its name', (
      tester,
    ) async {
      await showPhone(tester);
      final folder = onScreen(tester, tileOf(HomeTile.games));
      final writing = onScreen(tester, tileOf(HomeTile.writing));
      expect(folder.top, greaterThan(writing.bottom));
      expect(folder.left, writing.left);
      expect(folder.bottom, closeTo(screenHeight(tester), 0.5));
    });

    testWidgets('the shut folder is small glass with its games and no more', (
      tester,
    ) async {
      await showPhone(tester);
      final folder = find.byType(LandingFolderIcon);
      final glass = find.descendant(
        of: folder,
        matching: find.byType(LandingFolderGlass),
      );
      expect(tester.getSize(glass).width, lessThanOrEqualTo(64));
      expect(tester.getSize(glass).height, tester.getSize(glass).width);
      expect(glassColor(tester, folder).a, lessThan(0.4));
      expect(
        find.descendant(of: folder, matching: find.byType(ClipRRect)),
        findsNWidgets(PhoneGame.values.length),
      );
    });

    testWidgets('the wheel scrolls the page over the phone too', (
      tester,
    ) async {
      await showPhone(tester);
      expect(await wheel(tester, tileOf(HomeTile.work), 40), isTrue);
    });

    testWidgets('the keys that scroll stay with the page', (tester) async {
      await showPhone(tester);
      FocusScope.of(tester.element(tileOf(HomeTile.work))).nextFocus();
      await tester.pump();

      // The arrows scroll only in a browser, where test/phone.mjs tries them.
      for (final key in [
        LogicalKeyboardKey.pageDown,
        LogicalKeyboardKey.pageUp,
      ]) {
        expect(await tester.sendKeyEvent(key), isFalse, reason: key.keyLabel);
      }
    });
  });

  group('the games folder', () {
    Finder tileOf(HomeTile tile) => find.byKey(LandingWidgetGrid.keyFor(tile));
    Finder bunk() => find.bySemanticsLabel('Open Bunk');

    Offset besideTheGames(WidgetTester tester) =>
        tester.getCenter(find.byType(LandingWidgetGrid)) - const Offset(0, 190);

    bool isShutFolderInFocus() =>
        inFocus().findAncestorWidgetOfExactType<LandingFolderIcon>() != null;

    Future<void> settleFolder(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }

    Future<FakeHost> openGames(WidgetTester tester) async {
      final host = await showPhone(tester);
      await tester.tap(tileOf(HomeTile.games));
      await tester.pump(LandingGridViewModel.openDelay);
      await settleFolder(tester);
      return host;
    }

    /// The folder is on its way out and still to be seen.
    Future<void> closeHalfway(WidgetTester tester) async {
      await tester.tapAt(besideTheGames(tester));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Bunk'), findsOne);
    }

    testWidgets('the shut folder opens on a tap and holds the phone still', (
      tester,
    ) async {
      final host = await openGames(tester);
      expect(bunk(), findsOne);
      expect(find.text('Bunk'), findsOne);
      expect(host.isForward, isTrue);

      final phone = find.byKey(LandingPhone.motionKey);
      await tester.drag(phone, const Offset(80, 0));
      await tester.pump();
      expect(
        tester.widget<Transform>(phone).transform.getTranslation().x.abs(),
        lessThan(1),
      );
    });

    testWidgets('every game has a picture, and it loads', (tester) async {
      await openGames(tester);
      final pictures = find.descendant(
        of: find.byType(LandingGameLink),
        matching: find.byType(Image),
      );
      expect(pictures, findsNWidgets(PhoneGame.values.length));
      for (final picture in pictures.evaluate()) {
        final image = (picture.widget as Image).image;
        await tester.runAsync(() => precacheImage(image, picture));
      }
    });

    testWidgets('its words can be read over every tile, in both themes', (
      tester,
    ) async {
      final host = await openGames(tester);
      for (final isDark in [false, true]) {
        host.setting.value = _setting(isDark: isDark);
        await settleFolder(tester);
        final folder = find.byType(LandingGamesFolder);
        final veil = tester.widget<ColoredBox>(
          find.descendant(of: folder, matching: find.byType(ColoredBox)).first,
        );
        for (final tile in [
          HomeTile.work,
          HomeTile.writing,
          HomeTile.contact,
        ]) {
          final behind = Color.alphaBlend(
            glassColor(tester, folder),
            Color.alphaBlend(veil.color, tileColor(tester, tile)),
          );
          expect(
            _contrast(
              tester.widget<Text>(find.text('Bunk')).style!.color!,
              behind,
            ),
            greaterThanOrEqualTo(4.5),
            reason: '${tile.label}, ${isDark ? 'dark' : 'light'}',
          );
        }
      }
    });

    testWidgets('a game in the folder is a link to its page', (tester) async {
      await openGames(tester);
      final link = tester.widget<Link>(
        find.ancestor(of: find.text('Bunk'), matching: find.byType(Link)),
      );
      expect(link.uri!.path, '/game/bunk');
    });

    testWidgets('Enter on the open folder starts its first game', (
      tester,
    ) async {
      final host = await openGames(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(host.opened, ['/game/bunk']);
    });

    testWidgets('the tiles behind the open folder are out of reach', (
      tester,
    ) async {
      await openGames(tester);
      expect(find.semantics.byLabel('Open Work'), findsNothing);
      expect(tileOf(HomeTile.work).hitTestable(), findsNothing);
      for (var step = 0; step < 4; step++) {
        FocusManager.instance.primaryFocus!.nextFocus();
        await tester.pump();
        expect(tileInFocus() != null || isShutFolderInFocus(), isFalse);
      }
    });

    testWidgets('the focus that comes back from the page finds Bunk, not a '
        'tile behind it', (tester) async {
      await openGames(tester);
      final view = tester.view.viewId;
      for (final (state, direction) in [
        (ViewFocusState.unfocused, ViewFocusDirection.forward),
        (ViewFocusState.focused, ViewFocusDirection.backward),
      ]) {
        tester.binding.handleViewFocusChanged(
          ViewFocusEvent(viewId: view, state: state, direction: direction),
        );
        await tester.pump();
      }
      expect(tileInFocus() != null || isShutFolderInFocus(), isFalse);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleFolder(tester);
      expect(find.text('Bunk'), findsNothing);
    });

    testWidgets(
      'Enter opens Bunk by key after a press that was pulled off it',
      (
        tester,
      ) async {
        final host = await openGames(tester);
        final press = await tester.startGesture(tester.getCenter(bunk()));
        await tester.pump(const Duration(milliseconds: 200));
        await press.moveBy(const Offset(0, -150));
        await press.up();
        await tester.pump();

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(host.opened, ['/game/bunk']);
      },
    );

    testWidgets('Bunk shows its focus from the first key on', (tester) async {
      await openGames(tester);
      Color ring() {
        final icon = tester.widget<Container>(
          find
              .ancestor(
                of: find.descendant(
                  of: find.byType(LandingGameLink),
                  matching: find.byType(LandingGameIcon),
                ),
                matching: find.byType(Container),
              )
              .first,
        );
        final decoration = icon.foregroundDecoration! as BoxDecoration;
        return (decoration.border! as Border).top.color;
      }

      expect(ring(), Colors.transparent);
      await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      expect(ring(), isNot(Colors.transparent));
    });

    testWidgets('a tap beside the games closes the folder', (tester) async {
      final host = await openGames(tester);
      await tester.tapAt(besideTheGames(tester));
      await settleFolder(tester);
      expect(find.text('Bunk'), findsNothing);
      expect(find.semantics.byLabel('Open Work'), findsOne);
      expect(host.isForward, isFalse);
    });

    testWidgets('Escape closes the folder', (tester) async {
      await openGames(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleFolder(tester);
      expect(find.text('Bunk'), findsNothing);
      expect(isShutFolderInFocus(), isTrue);
    });

    testWidgets('a screen reader finds Bunk beside the button that closes the '
        'folder, not in it', (tester) async {
      await openGames(tester);
      final close = find.semantics.byLabel('Close Games').evaluate().single;
      expect(bunk(), findsOne);
      expect(close.hasChildren, isFalse);
    });

    testWidgets('a closing folder is no longer read out', (tester) async {
      await openGames(tester);
      await closeHalfway(tester);
      for (final label in ['Close Games', 'Open Bunk']) {
        expect(find.semantics.byLabel(label), findsNothing);
      }
      expect(find.semantics.byLabel('Open Work'), findsOne);
    });

    testWidgets('a closing folder starts no game', (tester) async {
      final host = await openGames(tester);
      await closeHalfway(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settleFolder(tester);
      expect(host.opened, isEmpty);
    });

    testWidgets('a key that opened the folder can open it again after Escape', (
      tester,
    ) async {
      final host = await showPhone(tester);
      final games = find.bySemanticsLabel('Open Games');
      tester.binding.performSemanticsAction(
        SemanticsActionEvent(
          type: SemanticsAction.focus,
          nodeId: tester.getSemantics(games).id,
          viewId: tester.view.viewId,
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(LandingGridViewModel.openDelay);
      await settleFolder(tester);
      expect(bunk(), findsOne);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleFolder(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(LandingGridViewModel.openDelay);
      await settleFolder(tester);
      expect(bunk(), findsOne);
      expect(host.opened, isEmpty);
    });

    testWidgets('a folder opened again while it closes can be closed again', (
      tester,
    ) async {
      await openGames(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(LandingGridViewModel.openDelay);
      await settleFolder(tester);
      expect(bunk(), findsOne);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleFolder(tester);
      expect(find.text('Bunk'), findsNothing);
    });
  });

  group('contact inside the phone', () {
    Finder inPhone(Finder finder) =>
        find.descendant(of: find.byType(LandingPhone), matching: finder);

    // Starts the cross-fade, runs it to the end, then lets AnimatedSwitcher
    // drop the outgoing child on the following frame.
    Future<void> settleSwitch(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
    }

    Future<FakeHost> openPhoneContact(WidgetTester tester) async {
      final host = await showPhone(tester);
      await tester.tap(
        find.byKey(LandingWidgetGrid.keyFor(HomeTile.contact)),
      );
      await tester.pump(LandingGridViewModel.openDelay);
      await settleSwitch(tester);
      return host;
    }

    testWidgets('contact tile swaps the grid for the form in the phone', (
      tester,
    ) async {
      await openPhoneContact(tester);

      expect(inPhone(find.text('Send message')), findsOneWidget);
      expect(find.byType(LandingWidgetGrid), findsNothing);
    });

    testWidgets('tiles that are still fading out are no longer read out', (
      tester,
    ) async {
      await showPhone(tester);
      await tester.tap(
        find.byKey(LandingWidgetGrid.keyFor(HomeTile.contact)),
      );
      await tester.pump(LandingGridViewModel.openDelay);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(LandingWidgetGrid), findsOneWidget);
      expect(find.semantics.byLabel('Open Work'), findsNothing);
    });

    testWidgets('back restores the grid, and a tap leaves no tile the focus', (
      tester,
    ) async {
      await openPhoneContact(tester);

      await tester.tap(find.byTooltip('Back to widgets'));
      await settleSwitch(tester);
      expect(find.byType(LandingWidgetGrid), findsOneWidget);
      expect(find.text('Send message'), findsNothing);
      expect(tileInFocus(), isNull);
    });

    for (final (way, keys) in [
      ('Escape', [LogicalKeyboardKey.escape]),
      ('the arrow', [LogicalKeyboardKey.tab, LogicalKeyboardKey.enter]),
    ]) {
      testWidgets('a key that closes the form by $way goes on from Contact', (
        tester,
      ) async {
        await openPhoneContact(tester);
        for (final key in keys) {
          await tester.sendKeyEvent(key);
          await tester.pump();
        }
        await settleSwitch(tester);
        expect(find.text('Send message'), findsNothing);
        expect(tileInFocus(), HomeTile.contact);
      });
    }

    testWidgets('escape restores the grid', (tester) async {
      await openPhoneContact(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleSwitch(tester);
      expect(find.byType(LandingWidgetGrid), findsOneWidget);
      expect(find.text('Send message'), findsNothing);
    });

    testWidgets('escape restores the grid from a form that a key opened', (
      tester,
    ) async {
      await showPhone(tester);
      focusTile(tester, HomeTile.contact);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(LandingGridViewModel.openDelay);
      await settleSwitch(tester);
      expect(find.text('Send message'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleSwitch(tester);
      expect(find.byType(LandingWidgetGrid), findsOneWidget);
      expect(find.text('Send message'), findsNothing);
    });

    testWidgets('a form opened again while it closes can be closed again', (
      tester,
    ) async {
      await openPhoneContact(tester);
      for (var turn = 0; turn < 3; turn++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump(LandingGridViewModel.openDelay);
        await tester.pump();
      }
      await settleSwitch(tester);
      expect(find.text('Send message'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleSwitch(tester);
      expect(find.text('Send message'), findsNothing);
      expect(tileInFocus(), HomeTile.contact);
    });

    testWidgets('phone ignores drag while the form is open', (tester) async {
      await openPhoneContact(tester);

      final phone = find.byKey(LandingPhone.motionKey);
      final gesture = await tester.startGesture(
        tester.getTopLeft(phone) + const Offset(150, 12),
      );
      for (var i = 0; i < 3; i++) {
        await gesture.moveBy(const Offset(24, 0));
        await tester.pump();
      }
      await gesture.up();
      await tester.pump();
      expect(
        tester.widget<Transform>(phone).transform.getTranslation().x.abs(),
        lessThan(1),
      );
    });

    testWidgets('send button is reachable inside the phone', (tester) async {
      await openPhoneContact(tester);

      final send = find.text('Send message');
      await tester.ensureVisible(send);
      await tester.pump(const Duration(milliseconds: 300));
      expect(send.hitTestable(), findsOneWidget);
    });

    testWidgets('a message goes through the page, and Escape still closes', (
      tester,
    ) async {
      final host = await openPhoneContact(tester);
      Future<void> write(Key field, String words) async {
        await tester.ensureVisible(find.byKey(field));
        await tester.enterText(find.byKey(field), words);
      }

      await write(ContactSection.messageFieldKey, 'An app for my shop');
      await write(ContactSection.nameFieldKey, 'Ada');
      await write(ContactSection.emailFieldKey, 'ada@example.com');
      final send = find.text('Send message');
      await tester.ensureVisible(send);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(send);
      await settleSwitch(tester);
      expect(host.sent.single.email, 'ada@example.com');
      expect(find.textContaining("I'll reply to ada@example.com"), findsOne);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleSwitch(tester);
      expect(find.byType(LandingWidgetGrid), findsOneWidget);
    });
  });

  testWidgets('tapping a tile gives a light haptic tick', (
    tester,
  ) async {
    await showPhone(tester);

    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        calls.add(call);
        return null;
      });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.tap(find.byKey(LandingWidgetGrid.keyFor(HomeTile.contact)));
    await tester.pump();
    expect(
      calls
          .where((call) => call.method == 'HapticFeedback.vibrate')
          .map((call) => call.arguments),
      ['HapticFeedbackType.selectionClick'],
    );
  });

  /// On-screen length of [finder]'s top edge: every scale above it counts,
  /// the phone's tilt does not.
  double shownWidth(WidgetTester tester, Finder finder) {
    final box = tester.renderObject<RenderBox>(finder);
    final toScreen = box.getTransformTo(null);
    return (MatrixUtils.transformPoint(toScreen, Offset(box.size.width, 0)) -
            MatrixUtils.transformPoint(toScreen, Offset.zero))
        .distance;
  }

  testWidgets('a pressed tile squishes and springs back', (
    tester,
  ) async {
    await showPhone(tester);

    final tile = find.byKey(LandingWidgetGrid.keyFor(HomeTile.writing));
    final rest = shownWidth(tester, tile);
    final press = await tester.startGesture(tester.getCenter(tile));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(shownWidth(tester, tile), lessThan(rest * 0.97));

    await press.cancel();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(shownWidth(tester, tile), moreOrLessEquals(rest, epsilon: 0.5));
  });

  testWidgets('dragging the phone does not keep a tile pressed', (
    tester,
  ) async {
    await showPhone(tester);

    final tile = find.byKey(LandingWidgetGrid.keyFor(HomeTile.writing));
    final rest = shownWidth(tester, tile);
    final drag = await tester.startGesture(tester.getCenter(tile));
    await tester.pump(const Duration(milliseconds: 50));
    await drag.moveBy(const Offset(60, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(shownWidth(tester, tile), moreOrLessEquals(rest, epsilon: 0.5));
    await drag.up();
    await tester.pump(const Duration(seconds: 2));
  });
}
