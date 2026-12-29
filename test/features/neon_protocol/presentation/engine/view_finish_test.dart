import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/view_finish.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/view_look.dart';

import '../../helpers/rendered_pixels.dart';

const _size = Size(400, 400);
const _lamp = Rect.fromLTWH(180, 180, 40, 40);
const ({int x, int y}) _besideTheLamp = (x: 175, y: 200);
const _warm = ViewLook(contrast: 1, saturation: 1, warmth: 0.06);
const _cool = ViewLook(contrast: 1, saturation: 1, warmth: -0.06);

Color _grey(int brightness) =>
    Color.fromARGB(0xFF, brightness, brightness, brightness);

void Function(Canvas canvas) _darkRoomWithALamp({int brightness = 0xFF}) =>
    (canvas) => canvas
      ..drawRect(Offset.zero & _size, Paint()..color = _grey(0))
      ..drawRect(_lamp, Paint()..color = _grey(brightness));

void Function(Canvas canvas) _flat(Color color) =>
    (canvas) => canvas.drawRect(Offset.zero & _size, Paint()..color = color);

void main() {
  Future<RenderedPixels> finished(
    WidgetTester tester,
    void Function(Canvas canvas) paintWorld, {
    bool glows = true,
    double time = 0,
    ViewFinish? finish,
  }) {
    final touches = finish ?? ViewFinish();
    addTearDown(touches.dispose);
    return drawn(
      tester,
      _size,
      (canvas) => touches.render(
        canvas,
        _size,
        detail: glows ? RenderDetail.finest : RenderDetail.high,
        time: time,
        paintWorld: paintWorld,
      ),
    );
  }

  group('the glow', () {
    Future<int> besideALampOf(
      WidgetTester tester,
      int brightness, {
      required bool glows,
    }) async {
      final pixels = await finished(
        tester,
        _darkRoomWithALamp(brightness: brightness),
        glows: glows,
      );
      return pixels.redAt(_besideTheLamp.x, _besideTheLamp.y);
    }

    testWidgets('of what is bright reaches into the dark beside it', (
      tester,
    ) async {
      final glowing = await besideALampOf(tester, 0xFF, glows: true);
      final plain = await besideALampOf(tester, 0xFF, glows: false);
      expect(glowing, greaterThan(plain + 15));
    });

    testWidgets('comes from nothing that is only middling bright', (
      tester,
    ) async {
      expect(
        await besideALampOf(tester, 0x99, glows: true),
        await besideALampOf(tester, 0x99, glows: false),
      );
    });

    testWidgets('costs no second look at the world', (tester) async {
      for (final glows in [true, false]) {
        var painted = 0;
        await finished(tester, (_) => painted++, glows: glows);
        expect(painted, 1, reason: 'glows: $glows');
      }
    });
  });

  group('the look of a place', () {
    Future<RenderedPixels> greyIn(WidgetTester tester, ViewLook look) =>
        finished(
          tester,
          _flat(_grey(0x80)),
          finish: ViewFinish()..settleOn(look),
        );

    int warmthOf(RenderedPixels pixels) =>
        pixels.redAt(200, 200) - pixels.blueAt(200, 200);

    testWidgets('warms or cools everything in it', (tester) async {
      expect(warmthOf(await greyIn(tester, _warm)), greaterThan(6));
      expect(warmthOf(await greyIn(tester, _cool)), lessThan(-6));
    });

    testWidgets('parts light from dark with its contrast', (tester) async {
      Future<int> spanWith(double contrast) async {
        final pixels = await finished(
          tester,
          (canvas) => canvas
            ..drawRect(Offset.zero & _size, Paint()..color = _grey(0x50))
            ..drawRect(_lamp, Paint()..color = _grey(0xB0)),
          glows: false,
          finish: ViewFinish()
            ..settleOn(
              ViewLook(contrast: contrast, saturation: 1, warmth: 0),
            ),
        );
        return pixels.redAt(200, 200) - pixels.redAt(100, 200);
      }

      expect(await spanWith(1.3), greaterThan(await spanWith(1) + 15));
    });

    testWidgets('makes colours fuller or paler with its saturation', (
      tester,
    ) async {
      Future<int> rednessWith(double saturation) async {
        final pixels = await finished(
          tester,
          _flat(const Color(0xFFA06060)),
          finish: ViewFinish()
            ..settleOn(
              ViewLook(contrast: 1, saturation: saturation, warmth: 0),
            ),
        );
        return pixels.redAt(200, 200) - pixels.greenAt(200, 200);
      }

      final plain = await rednessWith(1);
      expect(await rednessWith(1.4), greaterThan(plain + 10));
      expect(await rednessWith(0.6), lessThan(plain - 10));
    });

    testWidgets('comes on little by little as the player walks into it', (
      tester,
    ) async {
      Future<int> warmthAfter(double seconds) async {
        final finish = ViewFinish()..settleOn(_cool);
        if (seconds > 0) finish.easeTowards(_warm, seconds);
        return warmthOf(
          await finished(tester, _flat(_grey(0x80)), finish: finish),
        );
      }

      final cool = await warmthAfter(0);
      final soonAfter = await warmthAfter(0.2);
      final warm = await warmthAfter(30);
      expect(soonAfter, greaterThan(cool));
      expect(soonAfter, lessThan(warm));
      expect(warm, warmthOf(await greyIn(tester, _warm)));
    });
  });

  group('a view drawn with few pixels', () {
    Future<RenderedPixels> coarse(WidgetTester tester) {
      final finish = ViewFinish()..settleOn(ViewLook.plain);
      addTearDown(finish.dispose);
      return drawn(
        tester,
        _size,
        (canvas) => finish.render(
          canvas,
          _size,
          detail: RenderDetail.low,
          time: 0,
          pixelsPerPoint: 3,
          paintWorld: _darkRoomWithALamp(),
        ),
      );
    }

    testWidgets('is blown up to fill the whole of it, all in its place', (
      tester,
    ) async {
      final pixels = await coarse(tester);
      expect(pixels.redAt(200, 200), greaterThan(0xF0));
      expect(pixels.redAt(170, 200), lessThan(0x10));
      expect(pixels.redAt(230, 200), lessThan(0x10));
      expect(pixels.redAt(200, 230), lessThan(0x10));
    });

    test('has the same number of them on every screen', () {
      double drawnOn(Size size, double pixelsPerPoint) {
        final share = RenderDetail.low.shareOf(
          size,
          pixelsPerPoint: pixelsPerPoint,
        );
        return size.width * size.height * math.pow(pixelsPerPoint * share, 2);
      }

      final onALaptop = drawnOn(const Size(1280, 720), 1);
      expect(drawnOn(const Size(1280, 720), 2), closeTo(onALaptop, 1));
      expect(drawnOn(const Size(2560, 1440), 1), closeTo(onALaptop, 1));
    });

    test('is never drawn with more than the screen has', () {
      const phone = Size(200, 100);
      expect(RenderDetail.low.shareOf(phone, pixelsPerPoint: 1), 1);
      expect(RenderDetail.finest.shareOf(phone, pixelsPerPoint: 3), 1);
    });
  });

  group('the grain', () {
    List<int> redsAt(RenderedPixels pixels) => [
      for (var y = 0; y < 400; y += 3)
        for (var x = 0; x < 400; x += 3) pixels.redAt(x, y),
    ];

    testWidgets('roughens a flat colour and leaves it as bright as it was', (
      tester,
    ) async {
      final reds = redsAt(await finished(tester, _flat(_grey(0x80))));
      expect(reds.toSet().length, greaterThan(3));
      final mean = reds.reduce((sum, red) => sum + red) / reds.length;
      expect(mean, closeTo(0x80, 2));
      expect(reds, everyElement(inInclusiveRange(0x80 - 20, 0x80 + 20)));
    });

    testWidgets('is somewhere else a moment later', (tester) async {
      final world = _flat(_grey(0x80));
      final first = await finished(tester, world);
      expect((await finished(tester, world)).bytes, first.bytes);
      final later = await finished(tester, world, time: 1);
      expect(later.bytes, isNot(first.bytes));
    });
  });
}
