import 'dart:io';

import 'player_sheets/art.dart';
import 'player_sheets/figure.dart';
import 'player_sheets/pose.dart';

/// Draws the player crouching and crawling, seen from every side. The walk
/// sheets come from a jointed figure of his, and this poses the same one.
/// Chrome turns the drawings into pictures. Run from the project's root:
/// `dart run tool/generate_player_sheets.dart`
Future<void> main() async {
  final scratch = Directory.systemTemp.createTempSync('player_sheets');
  try {
    await Future.wait([
      for (final sheet in _sheets)
        for (final view in View.values) _makeSheet(sheet, view, scratch),
    ]);
  } finally {
    scratch.deleteSync(recursive: true);
  }
}

/// The figure is drawn at twice the size that the game shows him in.
const double _drawnLarger = 2;
const int _framesPerRow = 5;

const int _stillFrames = 4;
const int _movingFrames = 12;

/// Each sheet holds him keeping still, then getting there, then moving.
final List<_Sheet> _sheets = [
  (
    name: 'crouch',
    frameWidth: 240,
    frameHeight: 360,
    footRoom: 15.5,
    poses: [
      ..._cycle(_stillFrames, Pose.waiting),
      for (final share in [0.22, 0.52, 0.82, 1.07]) Pose.gettingDown(share),
      ..._cycle(_movingFrames, Pose.creeping),
    ],
  ),
  (
    name: 'crawl',
    frameWidth: 320,
    frameHeight: 230,
    footRoom: 60,
    poses: [
      ..._cycle(_stillFrames, Pose.lying),
      for (final share in [0.2, 0.45, 0.7, 0.9]) Pose.lyingDown(share),
      ..._cycle(_movingFrames, Pose.crawling),
    ],
  ),
];

typedef _Sheet = ({
  String name,
  int frameWidth,
  int frameHeight,
  double footRoom,
  List<Pose> poses,
});

List<Pose> _cycle(int frames, Pose Function(double share) poseAt) => [
  for (var frame = 0; frame < frames; frame++) poseAt(frame / frames),
];

Future<void> _makeSheet(_Sheet sheet, View view, Directory scratch) async {
  final name = '${sheet.name}_${view.assetName}';
  final width = _framesPerRow * sheet.frameWidth;
  final height =
      (sheet.poses.length / _framesPerRow).ceil() * sheet.frameHeight;
  final drawing = File('${scratch.path}/$name.svg')
    ..writeAsStringSync(
      '<svg xmlns="http://www.w3.org/2000/svg" width="$width" '
      'height="$height" viewBox="0 0 ${width * _drawnLarger} '
      '${height * _drawnLarger}">${_figuresOn(sheet, view)}</svg>',
    );
  final picture =
      '${Directory.current.path}/assets/images/neon_protocol/rice_$name.png';
  final result = await Process.run(_chrome, [
    '--headless=new',
    '--user-data-dir=${scratch.path}/$name',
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

String _figuresOn(_Sheet sheet, View view) => [
  for (final (index, pose) in sheet.poses.indexed)
    placed(
      drawFigure(view, pose),
      Point(
        (index % _framesPerRow + 0.5) * sheet.frameWidth * _drawnLarger,
        ((index ~/ _framesPerRow + 1) * sheet.frameHeight - sheet.footRoom) *
            _drawnLarger,
      ),
    ),
].join();
