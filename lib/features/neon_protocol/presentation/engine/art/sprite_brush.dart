import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';

typedef Corner = (double x, double y);

/// Paints one sprite on its pixel grid. Lamps and halos go on a second layer,
/// which the game adds over the fog, and any solid painted later hides them.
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

  void lamp(double x, double y, double width, double height, Color color) =>
      _lit(Path()..addRect(Rect.fromLTWH(x, y, width, height)), color);

  void lampPlate(List<Corner> corners, Color color) =>
      _lit(_polygon(corners), color);

  void lampDisc(Corner centre, double radius, Color color) =>
      _lit(Path()..addOval(_circle(centre, radius)), color);

  void lampRing(Corner centre, double outer, double inner, Color color) =>
      _lit(_ringPath(centre, outer, inner), color);

  void lampStrut(Corner from, Corner to, double width, Color color) =>
      _lit(_strutPath(from, to, width), color);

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
          NeonPalette.recess.withValues(alpha: top),
          NeonPalette.recess.withValues(alpha: bottom),
        ]),
    );
  }

  /// Paints the left half as given and the right half as its reflection.
  void mirrored(double axis, void Function() paintHalf) {
    paintHalf();
    flipped(axis, paintHalf);
  }

  void flipped(double axis, void Function() paint) => _transformed(
    (canvas) => canvas
      ..translate(axis * 2, 0)
      ..scale(-1, 1),
    paint,
  );

  void moved(
    double dx,
    double dy,
    void Function() paint, {
    double turn = 0,
    double size = 1,
    Corner pivot = (0, 0),
  }) {
    final (x, y) = pivot;
    _transformed(
      (canvas) => canvas
        ..translate(x + dx, y + dy)
        ..rotate(turn)
        ..scale(size)
        ..translate(-x, -y),
      paint,
    );
  }

  void within(List<Corner> corners, void Function() paint) => _transformed(
    (canvas) => canvas.clipPath(_polygon(corners), doAntiAlias: false),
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

  void _solid(Path path, Color color) {
    _body.drawPath(
      path,
      Paint()
        ..color = color
        ..isAntiAlias = false,
    );
    _light.drawPath(
      path,
      Paint()
        ..blendMode = BlendMode.clear
        ..isAntiAlias = false,
    );
  }

  /// The socket under a lamp is dark, or adding its light would bleach it.
  void _lit(Path path, Color color) {
    _body.drawPath(
      path,
      Paint()
        ..color = NeonPalette.recess
        ..blendMode = BlendMode.srcATop
        ..isAntiAlias = false,
    );
    _light.drawPath(
      path,
      Paint()
        ..color = color
        ..isAntiAlias = false,
    );
  }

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
/// shines through the fog.
class SpriteSheet {
  final PictureRecorder _bodies = PictureRecorder();
  final PictureRecorder _lights = PictureRecorder();
  late final Canvas _bodyCanvas = Canvas(_bodies);
  late final Canvas _lightCanvas = Canvas(_lights);

  /// The dark outline and the [rimLight] along the top edges keep a sprite's
  /// shape readable on bright walls and in thick fog.
  void add(
    Rect frame,
    void Function(SpriteBrush brush) paint, {
    Color? rimLight,
    bool isOutlined = true,
  }) {
    final (:body, :light) = _record(paint);
    _inFrame(_bodyCanvas, frame, (canvas) {
      if (isOutlined) _drawOutline(canvas, body);
      canvas.drawPicture(body);
    });
    _inFrame(_lightCanvas, frame, (canvas) {
      if (rimLight != null) _drawRim(canvas, frame.size, body, rimLight);
      canvas.drawPicture(light);
    });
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
    for (final side in const [
      Offset(1, 0),
      Offset(-1, 0),
      Offset(0, 1),
      Offset(0, -1),
    ]) {
      _drawSilhouette(canvas, body, NeonPalette.recess, side);
    }
  }

  static void _drawSilhouette(
    Canvas canvas,
    Picture body,
    Color color,
    Offset offset, {
    BlendMode blendMode = BlendMode.srcOver,
  }) {
    canvas
      ..saveLayer(
        null,
        Paint()
          ..blendMode = blendMode
          ..colorFilter = ColorFilter.mode(color, BlendMode.srcIn),
      )
      ..translate(offset.dx, offset.dy)
      ..drawPicture(body)
      ..restore();
  }

  static void _drawRim(Canvas canvas, Size size, Picture body, Color color) {
    canvas.saveLayer(Offset.zero & size, Paint());
    _drawSilhouette(canvas, body, color, Offset.zero);
    _drawSilhouette(
      canvas,
      body,
      color.withValues(alpha: 1),
      const Offset(0, 1),
      blendMode: BlendMode.dstOut,
    );
    canvas.restore();
  }
}
