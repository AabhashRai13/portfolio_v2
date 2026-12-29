import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show LogicalKeyboardKey, MethodCall, SystemChannels;
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/app/navigation/site_section.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/features/contact/domain/models/contact_message.dart';
import 'package:my_portfolio/features/contact/presentation/views/contact_section_view.dart';
import 'package:my_portfolio/features/landing/presentation/controllers/landing_grid_view_model.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_phone.dart';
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

void main() {
  testWidgets('the phone stands where the page puts it', (tester) async {
    final host = await showPhone(tester, scale: 0.8);
    expect(host.isDrawn, isTrue);
    final box = find.byType(FittedBox).first;
    expect(
      tester.getRect(box),
      const Offset(570, 160) & (LandingPhone.size * 0.8),
    );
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

  testWidgets('every tile but Contact is a link to its page', (tester) async {
    await showPhone(tester);
    final links = tester.widgetList<Link>(find.byType(Link));
    expect(links.map((link) => link.uri!.path), ['/work', '/about', '/blog']);
  });

  testWidgets('each tile is read out once, by what it opens', (tester) async {
    await showPhone(tester);
    for (final section in SiteSection.values) {
      expect(find.bySemanticsLabel('Open ${section.label}'), findsOne);
    }
  });

  testWidgets('the small words on every tile can be read, in both themes', (
    tester,
  ) async {
    final host = await showPhone(tester);
    for (final isDark in [false, true]) {
      host.setting.value = _setting(isDark: isDark);
      await tester.pumpAndSettle();
      for (final section in [
        SiteSection.work,
        SiteSection.writing,
        SiteSection.contact,
      ]) {
        final tile = find.byKey(LandingWidgetGrid.keyFor(section));
        final words = tester.widget<Text>(
          find.text(section.label.toUpperCase()),
        );
        final behind = tester.widget<Material>(
          find.descendant(of: tile, matching: find.byType(Material)),
        );
        expect(
          _contrast(words.style!.color!, behind.color!),
          greaterThanOrEqualTo(4.5),
          reason: '${section.label}, ${isDark ? 'dark' : 'light'}',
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
    final tile = find.byKey(LandingWidgetGrid.keyFor(SiteSection.work));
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
      final work = find.byKey(LandingWidgetGrid.keyFor(SiteSection.work));
      final writing = find.byKey(LandingWidgetGrid.keyFor(SiteSection.writing));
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

    final screen = find.byKey(LandingWidgetGrid.keyFor(SiteSection.work));
    final before = tester.getCenter(screen);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(LandingPhone.motionKey)),
    );
    // The drag starts at pointer-down, so all three moves count.
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();

    expect(tester.getCenter(screen).dy - before.dy, closeTo(90, 3));
    await gesture.up();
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
        find.byKey(LandingWidgetGrid.keyFor(SiteSection.contact)),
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

    testWidgets('back restores the grid ', (
      tester,
    ) async {
      await openPhoneContact(tester);

      await tester.tap(find.byTooltip('Back to widgets'));
      await settleSwitch(tester);
      expect(find.byType(LandingWidgetGrid), findsOneWidget);
      expect(find.text('Send message'), findsNothing);
    });

    testWidgets('escape restores the grid', (tester) async {
      await openPhoneContact(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settleSwitch(tester);
      expect(find.byType(LandingWidgetGrid), findsOneWidget);
      expect(find.text('Send message'), findsNothing);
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

    await tester.tap(find.byKey(LandingWidgetGrid.keyFor(SiteSection.contact)));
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

    final tile = find.byKey(LandingWidgetGrid.keyFor(SiteSection.writing));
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

    final tile = find.byKey(LandingWidgetGrid.keyFor(SiteSection.writing));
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
