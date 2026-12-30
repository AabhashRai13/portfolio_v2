import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/landing/domain/models/home_tile.dart';
import 'package:my_portfolio/features/landing/presentation/controllers/landing_grid_view_model.dart';

void main() {
  late List<HomeTile> opened;
  late List<double> notes;

  LandingGridViewModel create({bool tearDown = true}) {
    final viewModel = LandingGridViewModel(
      onOpen: opened.add,
      feedback: ({pitch = 1}) => notes.add(pitch),
    );
    if (tearDown) addTearDown(viewModel.dispose);
    return viewModel;
  }

  void press(LandingGridViewModel viewModel, HomeTile section) =>
      viewModel.pointerDown(
        section,
        position: Offset.zero,
        buttons: kPrimaryButton,
      );

  setUp(() {
    opened = [];
    notes = [];
  });

  group('hover and focus', () {
    test('hovering one tile grows it and shrinks the rest', () {
      final viewModel = create()..setHovered(HomeTile.work, isHovered: true);
      expect(viewModel.isActive(HomeTile.work), isTrue);
      expect(viewModel.hoverScaleFor(HomeTile.work), 1.04);
      expect(viewModel.hoverScaleFor(HomeTile.about), 0.94);

      viewModel.setHovered(HomeTile.work, isHovered: false);
      expect(viewModel.hoverScaleFor(HomeTile.work), 1);
      expect(viewModel.hoverScaleFor(HomeTile.about), 1);
    });

    test('focus makes a tile active when nothing is hovered', () {
      final viewModel = create()..setFocused(HomeTile.about, isFocused: true);
      expect(viewModel.isFocused(HomeTile.about), isTrue);
      expect(viewModel.isActive(HomeTile.about), isTrue);
    });
  });

  group('press', () {
    test('a primary press squishes the tile until release', () {
      final viewModel = create();
      press(viewModel, HomeTile.work);
      expect(viewModel.isPressed(HomeTile.work), isTrue);
      expect(
        viewModel.pressScaleFor(HomeTile.work),
        LandingGridViewModel.pressedScale,
      );
      expect(viewModel.pressScaleFor(HomeTile.about), 1);

      viewModel.pointerUp(HomeTile.work);
      expect(viewModel.isPressed(HomeTile.work), isFalse);
    });

    test('another mouse button does not press', () {
      final viewModel = create()
        ..pointerDown(
          HomeTile.work,
          position: Offset.zero,
          buttons: kSecondaryButton,
        );
      expect(viewModel.isPressed(HomeTile.work), isFalse);
    });

    test('moving past the touch slop is a drag and lets go', () {
      final viewModel = create();
      press(viewModel, HomeTile.work);
      viewModel.pointerMove(HomeTile.work, const Offset(kTouchSlop - 1, 0));
      expect(viewModel.isPressed(HomeTile.work), isTrue);

      viewModel.pointerMove(HomeTile.work, const Offset(kTouchSlop + 1, 0));
      expect(viewModel.isPressed(HomeTile.work), isFalse);
    });
  });

  group('open', () {
    testWidgets('a tap plays its note and opens a beat later', (tester) async {
      final viewModel = create();
      press(viewModel, HomeTile.about);
      viewModel
        ..pointerUp(HomeTile.about)
        ..activate(HomeTile.about);

      expect(notes, [LandingGridViewModel.pitchFor(HomeTile.about)]);
      expect(opened, isEmpty);
      // A finger already pressed and let go; no extra key squish.
      expect(viewModel.isPressed(HomeTile.about), isFalse);

      await tester.pump(LandingGridViewModel.openDelay);
      expect(opened, [HomeTile.about]);
    });

    testWidgets('taps during the beat are ignored', (tester) async {
      create()
        ..activate(HomeTile.work)
        ..activate(HomeTile.about);
      await tester.pump(LandingGridViewModel.openDelay);

      expect(notes, hasLength(1));
      expect(opened, [HomeTile.work]);
    });

    testWidgets('a key press squishes the tile for a moment', (tester) async {
      final viewModel = create()..activate(HomeTile.writing);
      expect(viewModel.isPressed(HomeTile.writing), isTrue);

      await tester.pump(LandingGridViewModel.keyPressHold);
      expect(viewModel.isPressed(HomeTile.writing), isFalse);
      await tester.pump(LandingGridViewModel.openDelay);
    });

    testWidgets('a key press after a drag still squishes', (tester) async {
      final viewModel = create();
      press(viewModel, HomeTile.work);
      viewModel
        ..pointerMove(HomeTile.work, const Offset(kTouchSlop + 1, 0))
        ..activate(HomeTile.about);
      expect(viewModel.isPressed(HomeTile.about), isTrue);
      await tester.pump(LandingGridViewModel.openDelay);
    });

    test('with reduced motion the page opens straight away', () {
      create()
        ..reduceMotion = true
        ..activate(HomeTile.work);
      expect(opened, [HomeTile.work]);
    });

    testWidgets('following a link plays its note and opens nothing', (
      tester,
    ) async {
      final viewModel = create();
      press(viewModel, HomeTile.work);
      expect(viewModel.follow(HomeTile.work), isTrue);
      expect(viewModel.follow(HomeTile.work), isFalse, reason: 'a key');
      await tester.pump(LandingGridViewModel.openDelay);
      expect(opened, isEmpty);
    });

    testWidgets('disposing during the beat cancels the open', (tester) async {
      create(tearDown: false)
        ..activate(HomeTile.work)
        ..dispose();
      await tester.pump(LandingGridViewModel.openDelay);
      expect(opened, isEmpty);
    });

    testWidgets('opens through the latest onOpen', (tester) async {
      final later = <HomeTile>[];
      create()
        ..activate(HomeTile.work)
        ..onOpen = later.add;
      await tester.pump(LandingGridViewModel.openDelay);
      expect(opened, isEmpty);
      expect(later, [HomeTile.work]);
    });
  });

  test('each tile plays its own note, falling from Work to Games', () {
    final pitches = [
      for (final tile in HomeTile.values) LandingGridViewModel.pitchFor(tile),
    ];
    expect(pitches.toSet(), hasLength(HomeTile.values.length));
    expect(pitches, [...pitches]..sort((a, b) => b.compareTo(a)));
    expect(LandingGridViewModel.pitchFor(HomeTile.contact), 1);
  });

  test('only the tiles that are pages have a route', () {
    expect(
      [for (final tile in HomeTile.values) tile.route],
      ['/work', '/about', '/blog', null, null],
    );
  });
}
