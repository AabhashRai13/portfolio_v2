/// Capitals and figures three pixels wide and five tall, for the writing on
/// signs and posters. Each glyph is its fifteen pixels, row by row.
abstract final class TinyFont {
  static const int glyphWidth = 3;
  static const int glyphHeight = 5;

  /// From the left edge of one letter to the left edge of the next.
  static const int advance = 4;

  static const Map<String, String> _glyphs = {
    'A': '.#.#.#####.##.#',
    'B': '##.#.###.#.###.',
    'C': '.###..#..#...##',
    'D': '##.#.##.##.###.',
    'E': '####..##.#..###',
    'F': '####..##.#..#..',
    'G': '.###..#.##.#.##',
    'H': '#.##.#####.##.#',
    'I': '###.#..#..#.###',
    'J': '..#..#..##.#.#.',
    'K': '#.##.###.#.##.#',
    'L': '#..#..#..#..###',
    'M': '#.########.##.#',
    'N': '##.#.##.##.##.#',
    'O': '.#.#.##.##.#.#.',
    'P': '##.#.###.#..#..',
    'Q': '.#.#.##.####.##',
    'R': '##.#.###.#.##.#',
    'S': '.###...#...###.',
    'T': '###.#..#..#..#.',
    'U': '#.##.##.##.####',
    'V': '#.##.##.##.#.#.',
    'W': '#.##.########.#',
    'X': '#.##.#.#.#.##.#',
    'Y': '#.##.#.#..#..#.',
    'Z': '###..#.#.#..###',
    '0': '####.##.##.####',
    '1': '.#.##..#..#.###',
    '2': '##...#.#.#..###',
    '3': '##...#.#...###.',
    '4': '#.##.####..#..#',
    '5': '####..##...###.',
    '6': '.###..####.####',
    '7': '###..#.#..#..#.',
    '8': '####.#####.####',
    '9': '####.####..###.',
    '.': '.............#.',
    '!': '.#..#..#.....#.',
    '-': '......###......',
    ':': '....#.....#....',
  };

  static int widthOf(String text) => text.length * advance - 1;

  /// The pixels of [letter] that are inked, counted from its top left.
  static Iterable<(int, int)> pixelsOf(String letter) sync* {
    final glyph = _glyphs[letter];
    if (glyph == null) return;
    for (var pixel = 0; pixel < glyph.length; pixel++) {
      if (glyph[pixel] == '#') yield (pixel % glyphWidth, pixel ~/ glyphWidth);
    }
  }
}
