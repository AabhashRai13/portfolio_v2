import 'dart:io';

import 'crouch_sheets/art.dart';
import 'crouch_sheets/figure.dart';
import 'crouch_sheets/pose.dart';

/// Draws the player crouching, as he is seen from every side. The walk sheets
/// come from a jointed figure of his, and this poses the same one. Chrome turns
/// the drawings into pictures. Run from the project's root:
/// `dart run tool/generate_crouch_sheets.dart`
Future<void> main() async {
  final scratch = Directory.systemTemp.createTempSync('crouch_sheets');
  try {
    await Future.wait([
      for (final view in View.values) _makeSheet(view, scratch),
    ]);
  } finally {
    scratch.deleteSync(recursive: true);
  }
}

/// The figure is drawn at twice the size that the game shows him in.
const double _frameWidth = 480;
const double _frameHeight = 720;
const double _floor = 689;
const int _framesPerRow = 5;

const int _waitingFrames = 4;
const int _creepingFrames = 12;

final List<Pose> _frames = [
  for (var frame = 0; frame < _waitingFrames; frame++)
    Pose.waiting(frame / _waitingFrames),
  for (final share in [0.22, 0.52, 0.82, 1.07]) Pose.gettingDown(share),
  for (var frame = 0; frame < _creepingFrames; frame++)
    Pose.creeping(frame / _creepingFrames),
];

Future<void> _makeSheet(View view, Directory scratch) async {
  final drawing = File('${scratch.path}/${view.assetName}.svg')
    ..writeAsStringSync(_sheetOf(view));
  final picture =
      '${Directory.current.path}/assets/images/neon_protocol/'
      'rice_crouch_${view.assetName}.png';
  const width = _framesPerRow * _frameWidth ~/ 2;
  final height = _rows * _frameHeight ~/ 2;
  final result = await Process.run(_chrome, [
    '--headless=new',
    '--user-data-dir=${scratch.path}/${view.assetName}',
    '--hide-scrollbars',
    '--force-device-scale-factor=1',
    '--default-background-color=00000000',
    '--window-size=$width,$height',
    '--screenshot=$picture',
    drawing.uri.toString(),
  ]);
  if (result.exitCode != 0) throw StateError('Chrome: ${result.stderr}');
  stdout.writeln(picture);
}

String get _chrome =>
    Platform.environment['CHROME'] ??
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';

int get _rows => (_frames.length / _framesPerRow).ceil();

String _sheetOf(View view) {
  const width = _framesPerRow * _frameWidth;
  final height = _rows * _frameHeight;
  final figures = [
    for (final (index, pose) in _frames.indexed)
      placed(
        drawFigure(view, pose),
        Point(
          (index % _framesPerRow + 0.5) * _frameWidth,
          index ~/ _framesPerRow * _frameHeight + _floor,
        ),
      ),
  ];
  return '<svg xmlns="http://www.w3.org/2000/svg" width="${width / 2}" '
      'height="${height / 2}" viewBox="0 0 $width $height">'
      '${figures.join()}</svg>';
}
