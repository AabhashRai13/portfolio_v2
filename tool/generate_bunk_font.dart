import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Builds the game's pixel font from the letters drawn below. Run from the
/// project's root: `dart run tool/generate_bunk_font.dart`
void main() {
  final font = buildFont();
  File('assets/fonts/BunkPixel.ttf').writeAsBytesSync(font);
  stdout.writeln('${_letters.length} letters, ${font.length} bytes');
}

/// One pixel of a letter. Ten of them make the line that a letter stands in,
/// so text set at a size of 10 has pixels one unit wide, and at 20 two.
const int _pixel = 100;
const int _unitsPerEm = 10 * _pixel;
const int _rowsAboveBaseline = 7;
const int _ascent = 8 * _pixel;
const int _descent = 2 * _pixel;
const int _gapBetweenLetters = 1;
const int _spaceWidth = 3;

/// Rows from the top, seven down to the baseline and up to two below it.
const Map<String, String> _letters = {
  'A': '.###.|#...#|#...#|#####|#...#|#...#|#...#',
  'B': '####.|#...#|#...#|####.|#...#|#...#|####.',
  'C': '.###.|#...#|#....|#....|#....|#...#|.###.',
  'D': '####.|#...#|#...#|#...#|#...#|#...#|####.',
  'E': '#####|#....|#....|####.|#....|#....|#####',
  'F': '#####|#....|#....|####.|#....|#....|#....',
  'G': '.###.|#...#|#....|#.###|#...#|#...#|.###.',
  'H': '#...#|#...#|#...#|#####|#...#|#...#|#...#',
  'I': '###|.#.|.#.|.#.|.#.|.#.|###',
  'J': '..###|...#.|...#.|...#.|...#.|#..#.|.##..',
  'K': '#...#|#..#.|#.#..|##...|#.#..|#..#.|#...#',
  'L': '#....|#....|#....|#....|#....|#....|#####',
  'M': '#...#|##.##|#.#.#|#.#.#|#...#|#...#|#...#',
  'N': '#...#|##..#|#.#.#|#..##|#...#|#...#|#...#',
  'O': '.###.|#...#|#...#|#...#|#...#|#...#|.###.',
  'P': '####.|#...#|#...#|####.|#....|#....|#....',
  'Q': '.###.|#...#|#...#|#...#|#.#.#|#..#.|.##.#',
  'R': '####.|#...#|#...#|####.|#.#..|#..#.|#...#',
  'S': '.####|#....|#....|.###.|....#|....#|####.',
  'T': '#####|..#..|..#..|..#..|..#..|..#..|..#..',
  'U': '#...#|#...#|#...#|#...#|#...#|#...#|.###.',
  'V': '#...#|#...#|#...#|#...#|#...#|.#.#.|..#..',
  'W': '#...#|#...#|#...#|#.#.#|#.#.#|##.##|#...#',
  'X': '#...#|#...#|.#.#.|..#..|.#.#.|#...#|#...#',
  'Y': '#...#|#...#|.#.#.|..#..|..#..|..#..|..#..',
  'Z': '#####|....#|...#.|..#..|.#...|#....|#####',
  'a': '.....|.....|.###.|....#|.####|#...#|.####',
  'b': '#....|#....|####.|#...#|#...#|#...#|####.',
  'c': '....|....|.###|#...|#...|#...|.###',
  'd': '....#|....#|.####|#...#|#...#|#...#|.####',
  'e': '.....|.....|.###.|#...#|#####|#....|.###.',
  'f': '..##|.#..|###.|.#..|.#..|.#..|.#..',
  'g': '.....|.....|.####|#...#|#...#|#...#|.####|....#|.###.',
  'h': '#....|#....|####.|#...#|#...#|#...#|#...#',
  'i': '#|.|#|#|#|#|#',
  'j': '..#|...|..#|..#|..#|..#|..#|#.#|.#.',
  'k': '#...|#...|#..#|#.#.|##..|#.#.|#..#',
  'l': '#|#|#|#|#|#|#',
  'm': '.....|.....|##.#.|#.#.#|#.#.#|#.#.#|#.#.#',
  'n': '.....|.....|####.|#...#|#...#|#...#|#...#',
  'o': '.....|.....|.###.|#...#|#...#|#...#|.###.',
  'p': '.....|.....|####.|#...#|#...#|#...#|####.|#....|#....',
  'q': '.....|.....|.####|#...#|#...#|#...#|.####|....#|....#',
  'r': '....|....|#.##|##..|#...|#...|#...',
  's': '.....|.....|.####|#....|.###.|....#|####.',
  't': '.#..|.#..|###.|.#..|.#..|.#..|..##',
  'u': '.....|.....|#...#|#...#|#...#|#...#|.####',
  'v': '.....|.....|#...#|#...#|#...#|.#.#.|..#..',
  'w': '.....|.....|#...#|#...#|#.#.#|#.#.#|.#.#.',
  'x': '.....|.....|#...#|.#.#.|..#..|.#.#.|#...#',
  'y': '.....|.....|#...#|#...#|#...#|#...#|.####|....#|.###.',
  'z': '.....|.....|#####|...#.|..#..|.#...|#####',
  '0': '.###.|#...#|#..##|#.#.#|##..#|#...#|.###.',
  '1': '..#..|.##..|..#..|..#..|..#..|..#..|.###.',
  '2': '.###.|#...#|....#|...#.|..#..|.#...|#####',
  '3': '.###.|#...#|....#|..##.|....#|#...#|.###.',
  '4': '...#.|..##.|.#.#.|#..#.|#####|...#.|...#.',
  '5': '#####|#....|####.|....#|....#|#...#|.###.',
  '6': '.###.|#....|#....|####.|#...#|#...#|.###.',
  '7': '#####|....#|...#.|..#..|..#..|..#..|..#..',
  '8': '.###.|#...#|#...#|.###.|#...#|#...#|.###.',
  '9': '.###.|#...#|#...#|.####|....#|....#|.###.',
  '.': '.|.|.|.|.|.|#',
  ',': '..|..|..|..|..|.#|.#|#.',
  '!': '#|#|#|#|#|.|#',
  '?': '.###.|#...#|....#|...#.|..#..|.....|..#..',
  "'": '#|#|.|.|.|.|.',
  '’': '#|#|.|.|.|.|.',
  '"': '#.#|#.#|...|...|...|...|...',
  ':': '.|.|#|.|.|#|.',
  ';': '..|..|.#|..|..|.#|.#|#.',
  '-': '...|...|...|###|...|...|...',
  '–': '.....|.....|.....|#####|.....|.....|.....',
  '—': '.....|.....|.....|#####|.....|.....|.....',
  '(': '.#|#.|#.|#.|#.|#.|.#',
  ')': '#.|.#|.#|.#|.#|.#|#.',
  '/': '....#|...#.|...#.|..#..|.#...|.#...|#....',
  '&': '.##..|#..#.|#..#.|.##..|#.#.#|#..#.|.##.#',
  '+': '.....|..#..|..#..|#####|..#..|..#..|.....',
  '×': '.....|#...#|.#.#.|..#..|.#.#.|#...#|.....',
  '%': '##..#|##.#.|...#.|..#..|.#...|.#.##|#..##',
  '°': '.#.|#.#|.#.|...|...|...|...',
  '←': '.....|..#..|.#...|#####|.#...|..#..|.....',
  '→': '.....|..#..|...#.|#####|...#.|..#..|.....',
  '*': '...|#.#|.#.|#.#|...|...|...',
  '#': '.#.#.|.#.#.|#####|.#.#.|#####|.#.#.|.#.#.',
};

typedef _Box = ({int left, int bottom, int right, int top});
typedef _Glyph = ({int advance, List<_Box> boxes});

Uint8List buildFont() {
  final codes = [..._letters.keys.map((letter) => letter.runes.single), 0x20]
    ..sort();
  final glyphs = <_Glyph>[
    (advance: 6 * _pixel, boxes: const []),
    for (final code in codes) _glyphOf(code),
  ];
  final outlines = glyphs.map(_outlineOf).toList();
  return _assemble({
    'OS/2': _os2(glyphs, codes),
    'cmap': _cmap(codes),
    'glyf': _concat(outlines),
    'head': _head(glyphs),
    'hhea': _hhea(glyphs),
    'hmtx': _hmtx(glyphs),
    'loca': _loca(outlines),
    'maxp': _maxp(glyphs),
    'name': _name(),
    'post': _post(),
  });
}

_Glyph _glyphOf(int code) {
  if (code == 0x20) {
    return (
      advance: (_spaceWidth + _gapBetweenLetters) * _pixel,
      boxes: const [],
    );
  }
  final rows = _letters[String.fromCharCode(code)]!.split('|');
  final boxes = <_Box>[];
  for (final (row, pixels) in rows.indexed) {
    var column = 0;
    while (column < pixels.length) {
      if (pixels[column] != '#') {
        column++;
        continue;
      }
      final start = column;
      while (column < pixels.length && pixels[column] == '#') {
        column++;
      }
      boxes.add((
        left: start * _pixel,
        right: column * _pixel,
        top: (_rowsAboveBaseline - row) * _pixel,
        bottom: (_rowsAboveBaseline - row - 1) * _pixel,
      ));
    }
  }
  return (
    advance: (rows.first.length + _gapBetweenLetters) * _pixel,
    boxes: boxes,
  );
}

int _left(_Glyph glyph) =>
    glyph.boxes.isEmpty ? 0 : glyph.boxes.map((box) => box.left).reduce(_min);
int _right(_Glyph glyph) =>
    glyph.boxes.isEmpty ? 0 : glyph.boxes.map((box) => box.right).reduce(_max);
int _bottom(_Glyph glyph) =>
    glyph.boxes.isEmpty ? 0 : glyph.boxes.map((box) => box.bottom).reduce(_min);
int _top(_Glyph glyph) =>
    glyph.boxes.isEmpty ? 0 : glyph.boxes.map((box) => box.top).reduce(_max);

int _min(int a, int b) => a < b ? a : b;
int _max(int a, int b) => a > b ? a : b;

/// Each box is its own clockwise contour of four corners.
Uint8List _outlineOf(_Glyph glyph) {
  if (glyph.boxes.isEmpty) return Uint8List(0);
  final out = _Writer()
    ..int16(glyph.boxes.length)
    ..int16(_left(glyph))
    ..int16(_bottom(glyph))
    ..int16(_right(glyph))
    ..int16(_top(glyph));
  for (var box = 0; box < glyph.boxes.length; box++) {
    out.uint16(box * 4 + 3);
  }
  out.uint16(0);
  const onCurve = 1;
  for (var point = 0; point < glyph.boxes.length * 4; point++) {
    out.uint8(onCurve);
  }
  final corners = [
    for (final box in glyph.boxes) ...[
      (box.left, box.top),
      (box.right, box.top),
      (box.right, box.bottom),
      (box.left, box.bottom),
    ],
  ];
  var last = 0;
  for (final (x, _) in corners) {
    out.int16(x - last);
    last = x;
  }
  last = 0;
  for (final (_, y) in corners) {
    out.int16(y - last);
    last = y;
  }
  return out.padded();
}

Uint8List _loca(List<Uint8List> outlines) {
  final out = _Writer();
  var offset = 0;
  for (final outline in outlines) {
    out.uint32(offset);
    offset += outline.length;
  }
  out.uint32(offset);
  return out.bytes();
}

Uint8List _hmtx(List<_Glyph> glyphs) {
  final out = _Writer();
  for (final glyph in glyphs) {
    out
      ..uint16(glyph.advance)
      ..int16(_left(glyph));
  }
  return out.bytes();
}

Uint8List _head(List<_Glyph> glyphs) =>
    (_Writer()
          ..uint32(0x00010000)
          ..uint32(0x00010000)
          ..uint32(0)
          ..uint32(0x5F0F3CF5)
          ..uint16(0x0003)
          ..uint16(_unitsPerEm)
          ..uint32(0)
          ..uint32(0xE5A3B000)
          ..uint32(0)
          ..uint32(0xE5A3B000)
          ..int16(glyphs.map(_left).reduce(_min))
          ..int16(glyphs.map(_bottom).reduce(_min))
          ..int16(glyphs.map(_right).reduce(_max))
          ..int16(glyphs.map(_top).reduce(_max))
          ..uint16(0)
          ..uint16(8)
          ..int16(2)
          ..int16(1)
          ..int16(0))
        .bytes();

Uint8List _hhea(List<_Glyph> glyphs) =>
    (_Writer()
          ..uint32(0x00010000)
          ..int16(_ascent)
          ..int16(-_descent)
          ..int16(0)
          ..uint16(glyphs.map((glyph) => glyph.advance).reduce(_max))
          ..int16(0)
          ..int16(0)
          ..int16(glyphs.map(_right).reduce(_max))
          ..int16(1)
          ..int16(0)
          ..int16(0)
          ..int16(0)
          ..int16(0)
          ..int16(0)
          ..int16(0)
          ..int16(0)
          ..uint16(glyphs.length))
        .bytes();

Uint8List _maxp(List<_Glyph> glyphs) {
  final mostBoxes = glyphs.map((glyph) => glyph.boxes.length).reduce(_max);
  final out = _Writer()
    ..uint32(0x00010000)
    ..uint16(glyphs.length)
    ..uint16(mostBoxes * 4)
    ..uint16(mostBoxes)
    ..uint16(0)
    ..uint16(0)
    ..uint16(2);
  for (var unused = 0; unused < 8; unused++) {
    out.uint16(0);
  }
  return out.bytes();
}

Uint8List _os2(List<_Glyph> glyphs, List<int> codes) {
  final averageAdvance =
      glyphs.map((glyph) => glyph.advance).reduce((a, b) => a + b) ~/
      glyphs.length;
  final out = _Writer()
    ..uint16(4)
    ..int16(averageAdvance)
    ..uint16(400)
    ..uint16(5)
    ..uint16(0);
  for (final value in const [650, 600, 0, 75, 650, 600, 0, 350, 50, 300, 0]) {
    out.int16(value);
  }
  for (var panose = 0; panose < 10; panose++) {
    out.uint8(0);
  }
  out
    ..uint32(1)
    ..uint32(0)
    ..uint32(0)
    ..uint32(0)
    ..tag('BUNK')
    ..uint16(0x0040)
    ..uint16(codes.first)
    ..uint16(codes.last)
    ..int16(_ascent)
    ..int16(-_descent)
    ..int16(0)
    ..uint16(_ascent)
    ..uint16(_descent)
    ..uint32(1)
    ..uint32(0)
    ..int16(5 * _pixel)
    ..int16(_rowsAboveBaseline * _pixel)
    ..uint16(0)
    ..uint16(0x20)
    ..uint16(0);
  return out.bytes();
}

/// Runs of neighbouring codes, whose glyphs follow in the same order.
Uint8List _cmap(List<int> codes) {
  final runs = <({int first, int last, int firstGlyph})>[];
  for (final (index, code) in codes.indexed) {
    final glyph = index + 1;
    if (runs.isNotEmpty && runs.last.last == code - 1) {
      final run = runs.removeLast();
      runs.add((first: run.first, last: code, firstGlyph: run.firstGlyph));
    } else {
      runs.add((first: code, last: code, firstGlyph: glyph));
    }
  }
  runs.add((first: 0xFFFF, last: 0xFFFF, firstGlyph: 0));
  final count = runs.length;
  var entrySelector = 0;
  while (2 << entrySelector <= count) {
    entrySelector++;
  }
  final searchRange = 2 << entrySelector;
  final table = _Writer()
    ..uint16(4)
    ..uint16(16 + count * 8)
    ..uint16(0)
    ..uint16(count * 2)
    ..uint16(searchRange)
    ..uint16(entrySelector)
    ..uint16(count * 2 - searchRange);
  for (final run in runs) {
    table.uint16(run.last);
  }
  table.uint16(0);
  for (final run in runs) {
    table.uint16(run.first);
  }
  for (final run in runs) {
    table.uint16(run.first == 0xFFFF ? 1 : run.firstGlyph - run.first);
  }
  for (var run = 0; run < count; run++) {
    table.uint16(0);
  }
  const windowsUnicode = (platform: 3, encoding: 1);
  const unicode = (platform: 0, encoding: 3);
  const firstTableAt = 4 + 2 * 8;
  final out = _Writer()
    ..uint16(0)
    ..uint16(2);
  for (final home in [unicode, windowsUnicode]) {
    out
      ..uint16(home.platform)
      ..uint16(home.encoding)
      ..uint32(firstTableAt);
  }
  return (out..add(table.bytes())).bytes();
}

Uint8List _name() {
  const names = {
    1: 'Bunk Pixel',
    2: 'Regular',
    3: 'Bunk Pixel Regular 1.0',
    4: 'Bunk Pixel',
    5: 'Version 1.0',
    6: 'BunkPixel-Regular',
  };
  final strings = _Writer();
  final out = _Writer()
    ..uint16(0)
    ..uint16(names.length)
    ..uint16(6 + names.length * 12);
  for (final MapEntry(key: id, value: name) in names.entries) {
    out
      ..uint16(3)
      ..uint16(1)
      ..uint16(0x0409)
      ..uint16(id)
      ..uint16(name.length * 2)
      ..uint16(strings.length);
    for (final unit in name.codeUnits) {
      strings.uint16(unit);
    }
  }
  return (out..add(strings.bytes())).bytes();
}

Uint8List _post() =>
    (_Writer()
          ..uint32(0x00030000)
          ..uint32(0)
          ..int16(-_pixel)
          ..int16(_pixel)
          ..uint32(0)
          ..uint32(0)
          ..uint32(0)
          ..uint32(0)
          ..uint32(0))
        .bytes();

Uint8List _concat(List<Uint8List> parts) {
  final out = _Writer();
  parts.forEach(out.add);
  return out.bytes();
}

/// Lays the tables out behind their directory and signs the whole file.
Uint8List _assemble(Map<String, Uint8List> tables) {
  final count = tables.length;
  var entrySelector = 0;
  while (2 << entrySelector <= count) {
    entrySelector++;
  }
  final searchRange = (1 << entrySelector) * 16;
  final out = _Writer()
    ..uint32(0x00010000)
    ..uint16(count)
    ..uint16(searchRange)
    ..uint16(entrySelector)
    ..uint16(count * 16 - searchRange);
  var offset = 12 + count * 16;
  var headAt = 0;
  for (final MapEntry(key: tag, value: table) in tables.entries) {
    if (tag == 'head') headAt = offset;
    out
      ..tag(tag)
      ..uint32(_checksum(table))
      ..uint32(offset)
      ..uint32(table.length);
    offset += _paddedLength(table.length);
  }
  for (final table in tables.values) {
    out
      ..add(table)
      ..pad();
  }
  final font = out.bytes();
  const checkSumAdjustmentAt = 8;
  ByteData.sublistView(font).setUint32(
    headAt + checkSumAdjustmentAt,
    (0xB1B0AFBA - _checksum(font)) & 0xFFFFFFFF,
  );
  return font;
}

int _paddedLength(int length) => (length + 3) & ~3;

int _checksum(Uint8List bytes) {
  final padded = Uint8List(_paddedLength(bytes.length))..setAll(0, bytes);
  final words = ByteData.sublistView(padded);
  var sum = 0;
  for (var at = 0; at < padded.length; at += 4) {
    sum = (sum + words.getUint32(at)) & 0xFFFFFFFF;
  }
  return sum;
}

/// Big-endian, as fonts are.
class _Writer {
  final BytesBuilder _out = BytesBuilder();

  int get length => _out.length;

  void uint8(int value) => _out.addByte(value & 0xFF);

  void uint16(int value) => _out.add([value >> 8 & 0xFF, value & 0xFF]);

  void int16(int value) => uint16(value & 0xFFFF);

  void uint32(int value) => this
    ..uint16(value >> 16 & 0xFFFF)
    ..uint16(value & 0xFFFF);

  void tag(String text) => _out.add(ascii.encode(text));

  void add(Uint8List bytes) => _out.add(bytes);

  void pad() {
    while (length % 4 != 0) {
      uint8(0);
    }
  }

  Uint8List padded() {
    pad();
    return bytes();
  }

  Uint8List bytes() => _out.toBytes();
}
