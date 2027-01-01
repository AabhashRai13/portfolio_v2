import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// What a picture looks like once drawn, one RGBA value per pixel.
class RenderedPixels {
  const RenderedPixels(this._bytes, this._width);

  final ByteData _bytes;
  final int _width;

  int at(int x, int y) => _bytes.getUint32((y * _width + x) * 4);

  int redAt(int x, int y) => at(x, y) >> 24 & 0xFF;
  int greenAt(int x, int y) => at(x, y) >> 16 & 0xFF;
  int blueAt(int x, int y) => at(x, y) >> 8 & 0xFF;
  int alphaAt(int x, int y) => at(x, y) & 0xFF;

  Uint8List get bytes => _bytes.buffer.asUint8List();
}

Future<RenderedPixels> pixelsOf(
  WidgetTester tester,
  Picture picture,
  Size size,
) async {
  final bytes = await tester.runAsync(() async {
    final image = await picture.toImage(
      size.width.toInt(),
      size.height.toInt(),
    );
    final data = await image.toByteData();
    image.dispose();
    return data;
  });
  picture.dispose();
  return RenderedPixels(bytes!, size.width.toInt());
}

Future<RenderedPixels> drawn(
  WidgetTester tester,
  Size size,
  void Function(Canvas canvas) draw,
) {
  final recorder = PictureRecorder();
  draw(Canvas(recorder));
  return pixelsOf(tester, recorder.endRecording(), size);
}
