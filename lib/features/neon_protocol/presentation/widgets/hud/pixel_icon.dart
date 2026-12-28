import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';

/// A small picture drawn pixel by pixel. Each letter of its [rows] names one
/// of its [colors], and a dot leaves the pixel empty.
class PixelArt {
  const PixelArt(this.rows, this.colors);

  factory PixelArt.of(PickupType item) => switch (item) {
    PickupType.phone || PickupType.radio => phone,
    PickupType.keys || PickupType.frontDoorKey => key,
    PickupType.boltCutters => tool,
    PickupType.ball => ball,
    PickupType.marbles => marbles,
    PickupType.duster => duster,
  };

  final List<String> rows;
  final Map<String, Color> colors;

  int get width => rows.first.length;
  int get height => rows.length;

  static const _outline = Color(0xFF14151A);
  static const _steelLight = Color(0xFFC9CED2);
  static const _screen = Color(0xFF9FD3E6);
  static const _brassShade = Color(0xFFA5762B);

  static const phone = PixelArt(
    [
      '.#######.',
      '#sssssss#',
      '#sbbbbbs#',
      '#sbwwbbs#',
      '#sbbbbbs#',
      '#sbwwwbs#',
      '#sbbbbbs#',
      '#sbbgbbs#',
      '#sssssss#',
      '#sss#sss#',
      '.#######.',
    ],
    {
      '#': _outline,
      's': GamePalette.slateLight,
      'b': _screen,
      'w': GamePalette.chalk,
      'g': GamePalette.exitGreen,
    },
  );

  static const key = PixelArt(
    [
      '..###......',
      '.#aaa#.....',
      '#aa#aa#####',
      '#a#.#aaaaa#',
      '#aa#aa#a#a#',
      '.#aaa#.#o#o',
      '..###......',
    ],
    {'#': _outline, 'a': GamePalette.pencil, 'o': _brassShade},
  );

  static const ball = PixelArt(
    [
      '...#####...',
      '..#wwkww#..',
      '.#wwwkwww#.',
      '#wwwkkkwww#',
      '#kkkkkkkkk#',
      '#wwwkkkwww#',
      '#wwwkwkwww#',
      '#wwkwwwkww#',
      '.#kwwwwwk#.',
      '..#wwwww#..',
      '...#####...',
    ],
    {'#': _outline, 'w': GamePalette.chalk, 'k': GamePalette.slate},
  );

  static const marbles = PixelArt(
    [
      '..##...##..',
      '.#rr#.#bb#.',
      '#rwrr#bwbb#',
      '#rrrr#bbbb#',
      '.#rr###bb#.',
      '..##yyy##..',
      '...#ywyy#..',
      '...#yyyy#..',
      '....#yy#...',
      '.....##....',
    ],
    {
      '#': _outline,
      'r': GamePalette.alarm,
      'b': _screen,
      'y': GamePalette.pencil,
      'w': GamePalette.chalk,
    },
  );

  /// Felt on a wooden back, with the chalk still on it.
  static const duster = PixelArt(
    [
      '.#########.',
      '#ooooooooo#',
      '#ooooooooo#',
      '#fffffffff#',
      '#fffffffff#',
      '#wfwfwfwfw#',
      '.#########.',
    ],
    {
      '#': _outline,
      'o': _brassShade,
      'f': GamePalette.slateLight,
      'w': GamePalette.chalk,
    },
  );

  static const tool = PixelArt(
    [
      '.##....##.',
      '#ss#..#ss#',
      '.#ss##ss#.',
      '..#ssss#..',
      '..#rssr#..',
      '.#rr##rr#.',
      '#rr#..#rr#',
      '#r#....#r#',
      '.#......#.',
    ],
    {'#': _outline, 's': _steelLight, 'r': GamePalette.alarm},
  );

  static const heart = PixelArt(
    [
      '.##...##.',
      '#rr#.#rr#',
      '#rwr#rrr#',
      '#rrrrrrr#',
      '.#rrrrr#.',
      '..#rrr#..',
      '...#r#...',
      '....#....',
    ],
    {'#': _outline, 'r': GamePalette.alarm, 'w': GamePalette.chalk},
  );

  /// A detention slip.
  static const slip = PixelArt(
    [
      '########.',
      '#wwwwww##',
      '#w###www#',
      '#wwwwwww#',
      '#w#####w#',
      '#wwwwwww#',
      '#w###wrw#',
      '#wwwwwww#',
      '#########',
    ],
    {'#': _outline, 'w': GamePalette.chalk, 'r': GamePalette.alarm},
  );

  static const shoe = PixelArt(
    [
      '.###.....',
      '.#cc#....',
      '.#ccc##..',
      '##cccccc#',
      '#ccccccc#',
      '#########',
    ],
    {'#': _outline, 'c': GamePalette.chalk},
  );

  /// Somebody bent low, on his toes.
  static const creeper = PixelArt(
    [
      '................',
      '.........cccc...',
      '........cccccc..',
      '........cccccc..',
      '........cccccc..',
      '....cccc.cccc...',
      '..ccccccc.......',
      '.ccccccccccccc..',
      '.cccccccc..ccc..',
      '.ccccccc........',
      '.cccccccccc.....',
      '..cccccccccc....',
      '..ccc....ccc....',
      '.ccc.....ccc....',
      '.cc......cc.....',
      'cccc.....cccc...',
    ],
    {'c': GamePalette.chalk},
  );

  static const pin = PixelArt(
    [
      '.aaaaa.',
      'aaaaaaa',
      'aa...aa',
      'aa...aa',
      'aaaaaaa',
      '.aaaaa.',
      '..aaa..',
      '...a...',
    ],
    {'a': GamePalette.chalkDim},
  );

  static const eyeOpen = PixelArt(
    [
      '...#####...',
      '.##wwwww##.',
      '#wwwkkkwww#',
      '#wwwk#kwww#',
      '#wwwkkkwww#',
      '.##wwwww##.',
      '...#####...',
    ],
    {'#': _outline, 'w': GamePalette.chalk, 'k': GamePalette.ink},
  );

  static const eyeShut = PixelArt(
    [
      '...........',
      '...........',
      'c.........c',
      '.cc.....cc.',
      '...ccccc...',
      '..c..c..c..',
      '...........',
    ],
    {'c': GamePalette.chalkDim},
  );
}

/// Draws a [PixelArt] with each of its pixels [scale] wide.
class PixelIcon extends StatelessWidget {
  const PixelIcon(
    this.art, {
    this.scale = 3,
    this.tint,
    this.semanticLabel,
    super.key,
  });

  final PixelArt art;
  final int scale;

  /// Paints every pixel this colour, as a silhouette.
  final Color? tint;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    child: CustomPaint(
      size: Size(art.width * scale.toDouble(), art.height * scale.toDouble()),
      painter: _PixelArtPainter(art, scale, tint),
    ),
  );
}

class _PixelArtPainter extends CustomPainter {
  const _PixelArtPainter(this.art, this.scale, this.tint);

  final PixelArt art;
  final int scale;
  final Color? tint;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    for (final (y, row) in art.rows.indexed) {
      for (var x = 0; x < row.length; x++) {
        final color = art.colors[row[x]];
        if (color == null) continue;
        canvas.drawRect(
          Rect.fromLTWH(
            x * scale.toDouble(),
            y * scale.toDouble(),
            scale.toDouble(),
            scale.toDouble(),
          ),
          paint..color = tint ?? color,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PixelArtPainter old) =>
      old.art != art || old.scale != scale || old.tint != tint;
}
