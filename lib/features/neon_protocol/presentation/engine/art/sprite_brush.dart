import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';

typedef Corner = (double x, double y);

/// Paints one sprite on its pixel grid. Halos go on a second layer, which the
/// game adds on top as light.
class SpriteBrush {
  SpriteBrush(this._body, this._light);

  final Canvas _body;
  final Canvas _light;

  void plate(List<Corner> corners, Color color) =>
      _solid(_polygon(corners), color);

  void box(double x, double y, double width, double height, Color color) =>
      _solid(Path()..addRect(Rect.fromLTWH(x, y, width, height)), color);

  void disc(Corner centre, double radius, Color color) =>
      _solid(Path()..addOval(_circle(centre, radius)), color);

  void ring(Corner centre, double outer, double inner, Color color) =>
      _solid(_ringPath(centre, outer, inner), color);

  void strut(Corner from, Corner to, double width, Color color) =>
      _solid(_strutPath(from, to, width), color);

  void halo(
    Corner centre,
    double radius,
    Color color, {
    double strength = 0.6,
  }) {
    final (x, y) = centre;
    _light.drawCircle(
      Offset(x, y),
      radius,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = Gradient.radial(
          Offset(x, y),
          radius,
          [
            color.withValues(alpha: strength),
            color.withValues(alpha: strength * 0.35),
            color.withValues(alpha: strength * 0.08),
            color.withValues(alpha: 0),
          ],
          const [0, 0.35, 0.7, 1],
        ),
    );
  }

  /// Darkens everything solid so far from [top] to [bottom].
  void shade(Rect area, {required double top, required double bottom}) {
    _body.drawRect(
      area,
      Paint()
        ..blendMode = BlendMode.srcATop
        ..shader = Gradient.linear(area.topCenter, area.bottomCenter, [
          SchoolColors.shadow.withValues(alpha: top),
          SchoolColors.shadow.withValues(alpha: bottom),
        ]),
    );
  }

  void flipped(double axis, void Function() paint) => _transformed(
    (canvas) => canvas
      ..translate(axis * 2, 0)
      ..scale(-1, 1),
    paint,
  );

  void moved(double dx, double dy, void Function() paint) =>
      _transformed((canvas) => canvas.translate(dx, dy), paint);

  void withinDisc(Corner centre, double radius, void Function() paint) =>
      _transformed(
        (canvas) => canvas.clipPath(
          Path()..addOval(_circle(centre, radius)),
          doAntiAlias: false,
        ),
        paint,
      );

  void _transformed(
    void Function(Canvas canvas) transform,
    void Function() paint,
  ) {
    for (final canvas in [_body, _light]) {
      canvas.save();
      transform(canvas);
    }
    paint();
    _body.restore();
    _light.restore();
  }

  void _solid(Path path, Color color) => _body.drawPath(
    path,
    Paint()
      ..color = color
      ..isAntiAlias = false,
  );

  static Rect _circle(Corner centre, double radius) =>
      Rect.fromCircle(center: Offset(centre.$1, centre.$2), radius: radius);

  static Path _polygon(List<Corner> corners) =>
      Path()..addPolygon([for (final (x, y) in corners) Offset(x, y)], true);

  static Path _ringPath(Corner centre, double outer, double inner) => Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(_circle(centre, outer))
    ..addOval(_circle(centre, inner));

  static Path _strutPath(Corner from, Corner to, double width) {
    final (x0, y0) = from;
    final (x1, y1) = to;
    final length = math.sqrt(math.pow(x1 - x0, 2) + math.pow(y1 - y0, 2));
    final acrossX = -(y1 - y0) / length * width / 2;
    final acrossY = (x1 - x0) / length * width / 2;
    return _polygon([
      (x0 + acrossX, y0 + acrossY),
      (x1 + acrossX, y1 + acrossY),
      (x1 - acrossX, y1 - acrossY),
      (x0 - acrossX, y0 - acrossY),
    ]);
  }
}

/// Collects sprites into two pictures of one layout: what is solid, and what
/// gives light.
class SpriteSheet {
  final PictureRecorder _bodies = PictureRecorder();
  final PictureRecorder _lights = PictureRecorder();
  late final Canvas _bodyCanvas = Canvas(_bodies);
  late final Canvas _lightCanvas = Canvas(_lights);

  /// The dark outline keeps a sprite's shape readable on any background.
  void add(
    Rect frame,
    void Function(SpriteBrush brush) paint, {
    bool isOutlined = true,
  }) {
    final (:body, :light) = _record(paint);
    _inFrame(_bodyCanvas, frame, (canvas) {
      if (isOutlined) _drawOutline(canvas, body);
      canvas.drawPicture(body);
    });
    _inFrame(_lightCanvas, frame, (canvas) => canvas.drawPicture(light));
    body.dispose();
    light.dispose();
  }

  ({Picture body, Picture light}) finish() =>
      (body: _bodies.endRecording(), light: _lights.endRecording());

  static ({Picture body, Picture light}) _record(
    void Function(SpriteBrush brush) paint,
  ) {
    final body = PictureRecorder();
    final light = PictureRecorder();
    paint(SpriteBrush(Canvas(body), Canvas(light)));
    return (body: body.endRecording(), light: light.endRecording());
  }

  static void _inFrame(
    Canvas canvas,
    Rect frame,
    void Function(Canvas canvas) paint,
  ) {
    canvas
      ..save()
      ..clipRect(frame, doAntiAlias: false)
      ..translate(frame.left, frame.top);
    paint(canvas);
    canvas.restore();
  }

  static void _drawOutline(Canvas canvas, Picture body) {
    final outline = Paint()
      ..colorFilter = const ColorFilter.mode(
        SchoolColors.outline,
        BlendMode.srcIn,
      );
    for (final (dx, dy) in const [(1.0, 0.0), (-1.0, 0.0), (0.0, -1.0)]) {
      canvas
        ..saveLayer(null, outline)
        ..translate(dx, dy)
        ..drawPicture(body)
        ..restore();
    }
  }
}
