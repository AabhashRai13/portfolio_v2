import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/tiny_font.dart';

/// Paints a texture with hard edges on its own pixel grid.
class PixelPainter {
  PixelPainter(this._canvas);

  final Canvas _canvas;

  void box(double x, double y, double width, double height, Color color) =>
      _canvas.drawRect(Rect.fromLTWH(x, y, width, height), _flat(color));

  void disc(double x, double y, double radius, Color color) =>
      _canvas.drawCircle(Offset(x, y), radius, _flat(color));

  void oval(double x, double y, double width, double height, Color color) =>
      _canvas.drawOval(Rect.fromLTWH(x, y, width, height), _flat(color));

  void circle(double x, double y, double radius, double width, Color color) =>
      _canvas.drawCircle(Offset(x, y), radius, _stroke(width, color));

  void line(Offset from, Offset to, double width, Color color) =>
      _canvas.drawLine(from, to, _stroke(width, color));

  void shape(List<Offset> corners, Color color) =>
      _canvas.drawPath(Path()..addPolygon(corners, true), _flat(color));

  /// Capitals and figures, each pixel of them [scale] pixels wide.
  void text(double x, double y, String words, Color color, {double scale = 1}) {
    for (var letter = 0; letter < words.length; letter++) {
      final left = x + letter * TinyFont.advance * scale;
      for (final (column, row) in TinyFont.pixelsOf(words[letter])) {
        box(left + column * scale, y + row * scale, scale, scale, color);
      }
    }
  }

  /// As [text], with the words set evenly about [middle].
  void centredText(
    double middle,
    double y,
    String words,
    Color color, {
    double scale = 1,
  }) => text(
    (middle - TinyFont.widthOf(words) * scale / 2).roundToDouble(),
    y,
    words,
    color,
    scale: scale,
  );

  /// Turns the pixels in this area transparent again.
  void erase(double x, double y, double width, double height) =>
      _canvas.drawRect(
        Rect.fromLTWH(x, y, width, height),
        Paint()..blendMode = BlendMode.clear,
      );

  void fade(
    double x,
    double y,
    double width,
    double height,
    Color top,
    Color bottom, {
    double step = 1,
  }) {
    for (var row = 0.0; row < height; row += step) {
      box(x, y + row, width, step, Color.lerp(top, bottom, row / height)!);
    }
  }

  void bevel(
    double x,
    double y,
    double width,
    double height, {
    required Color light,
    required Color shade,
  }) => this
    ..box(x, y, width, 1, light)
    ..box(x, y, 1, height, light)
    ..box(x, y + height - 1, width, 1, shade)
    ..box(x + width - 1, y, 1, height, shade);

  /// Small light and dark marks strewn over a square texture.
  void speckle({
    required int seed,
    required int marks,
    double size = 64,
    double strength = 0.12,
    int longest = 4,
  }) {
    final random = math.Random(seed);
    for (var mark = 0; mark < marks; mark++) {
      final shade = random.nextBool()
          ? SchoolColors.white
          : SchoolColors.shadow;
      box(
        random.nextInt(size.toInt()).toDouble(),
        random.nextInt(size.toInt()).toDouble(),
        1.0 + random.nextInt(longest),
        1,
        shade.withValues(alpha: strength * (0.3 + 0.7 * random.nextDouble())),
      );
    }
  }

  static Paint _flat(Color color) => Paint()
    ..color = color
    ..isAntiAlias = false;

  static Paint _stroke(double width, Color color) => _flat(color)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;
}

Picture recordPixels(void Function(PixelPainter pixels) paint) {
  final recorder = PictureRecorder();
  paint(PixelPainter(Canvas(recorder)));
  return recorder.endRecording();
}
