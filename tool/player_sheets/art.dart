import 'dart:math' as math;

const String _ink = '#211a26';
const String _hair = '#24202b';
const String _hairShine = '#5b5670';
const String _skin = '#e8b88d';
const String _skinShade = '#c79d7e';
const String _farSkin = '#b38c75';
const String _blush = '#dd8f72';
const String _jacket = '#b8472b';
const String _jacketShade = '#8f392d';
const String _hem = '#33252c';
const String _hemRib = '#6b4d50';
const String _shirt = '#f1e7d2';
const String _shirtShade = '#d7cdbf';
const String _tie = '#2e4a5c';
const String _gold = '#d9a441';
const String _farGold = '#a87e3d';
const String _farShoe = '#baafa8';
const String _pack = '#5d6b46';
const String _packShade = '#4c5341';
const String _jeans = '#39465a';
const String _jeansShade = '#313850';

class Point {
  const Point(this.x, this.y);

  final double x;
  final double y;

  Point operator +(Point other) => Point(x + other.x, y + other.y);

  Point operator *(double factor) => Point(x * factor, y * factor);
}

enum Cloth {
  jeans(_jeans, _jeansShade),
  farJeans(_jeansShade, _jeansShade),
  sleeve(_jacket, _jacketShade),
  farSleeve(_jacketShade, _jacketShade);

  const Cloth(this.color, this.shade);

  final String color;
  final String shade;
}

String placed(
  String art,
  Point at, {
  double degrees = 0,
  double across = 1,
  double down = 1,
}) =>
    '<g transform="translate(${_short(at.x)} ${_short(at.y)}) '
    'rotate(${_short(degrees)}) scale($across $down)">$art</g>';

/// Two tapering lengths of cloth that share one outline at the joint.
String drawLimb(
  Point root,
  Point middle,
  Point end, {
  required (double, double, double) radii,
  required Cloth cloth,
  required bool isLowerOnTop,
}) {
  final (atRoot, atMiddle, atEnd) = radii;
  final upper = _tapered(root, atRoot, middle, atMiddle);
  final lower = _tapered(middle, atMiddle, end, atEnd);
  final [under, over] = isLowerOnTop ? [upper, lower] : [lower, upper];
  final [underLine, overLine] = isLowerOnTop
      ? [(root, middle, atRoot), (middle, end, atMiddle)]
      : [(middle, end, atMiddle), (root, middle, atRoot)];
  String outlined(String path) => _shape(path, cloth.color, line: 9);
  String shaded(String path, (Point, Point, double) line) =>
      _clipped(path, cloth.color, _shadeAlong(line, cloth.shade));
  return outlined(under) +
      outlined(over) +
      shaded(under, underLine) +
      shaded(over, overLine);
}

/// Along the left side, away from the light.
String _shadeAlong((Point, Point, double) line, String color) {
  final (from, to, radius) = line;
  final aside = Point(-radius * 0.42, radius * 0.1);
  final (a, b) = (from + aside, to + aside);
  return _line('M${_at(a)} L${_at(b)}', color, radius * 0.84);
}

/// The outline of two circles and what is between them.
String _tapered(Point from, double fromRadius, Point to, double toRadius) {
  final (dx, dy) = (to.x - from.x, to.y - from.y);
  final length = math.sqrt(dx * dx + dy * dy);
  if (length <= (fromRadius - toRadius).abs() + 0.5) {
    return _circle(from, math.max(fromRadius, toRadius));
  }
  final way = math.atan2(dy, dx);
  final opening = math.acos((fromRadius - toRadius) / length);
  Point on(Point centre, double radius, double angle) => Point(
    centre.x + radius * math.cos(angle),
    centre.y + radius * math.sin(angle),
  );
  final a = on(from, fromRadius, way + opening);
  final b = on(to, toRadius, way + opening);
  final c = on(to, toRadius, way - opening);
  final d = on(from, fromRadius, way - opening);
  final (big, small) = (_short(fromRadius), _short(toRadius));
  return 'M${_at(a)} L${_at(b)} A$small,$small 0 0 0 ${_at(c)} '
      'L${_at(d)} A$big,$big 0 1 0 ${_at(a)}Z';
}

String _circle(Point centre, double radius) {
  final r = _short(radius);
  final left = _at(Point(centre.x - radius, centre.y));
  final right = _at(Point(centre.x + radius, centre.y));
  return 'M$left A$r,$r 0 1 0 $right A$r,$r 0 1 0 ${left}Z';
}

String _at(Point point) => '${_short(point.x)},${_short(point.y)}';

String _short(double value) => value.toStringAsFixed(1);

String _shape(String path, String fill, {double line = 5}) =>
    '<path d="$path" fill="$fill" stroke="$_ink" stroke-width="$line" '
    'stroke-linejoin="round" stroke-linecap="round"/>';

String _patch(String path, String fill) => '<path d="$path" fill="$fill"/>';

String _line(String path, String color, double width) =>
    '<path d="$path" fill="none" stroke="$color" stroke-width="$width" '
    'stroke-linejoin="round" stroke-linecap="round"/>';

String _dot(double x, double y, double across, double down, String fill) =>
    '<ellipse cx="$x" cy="$y" rx="$across" ry="$down" fill="$fill"/>';

int _clips = 0;

String _clipped(String path, String fill, String inside) {
  final id = 'clip${_clips++}';
  return '<clipPath id="$id"><path d="$path"/></clipPath>'
      '${_patch(path, fill)}<g clip-path="url(#$id)">$inside</g>';
}

/// Something with a pattern on it and an outline round the whole.
String _outlined(String path, String fill, String inside, {double line = 5}) =>
    _clipped(path, fill, inside) + _line('${path}Z', _ink, line);

String _strap(String path) => _line(path, _ink, 13) + _line(path, _pack, 7);

final String nearHand = _hand(_skin);
final String farHand = _hand(_farSkin);

String _hand(String skin) =>
    _shape(
      'M-13,-6 C-19,6 -17,24 -6,29 C4,33 16,28 17,16 C18,4 14,-6 10,-9Z',
      skin,
    ) +
    _shape('M9,-5 C19,-4 23,5 18,14 C14,18 9,14 10,8', skin, line: 4) +
    _line('M-6,28 L-5,19 M4,30 L4,21', _ink, 3);

String sideOfShoe({required bool isFar}) {
  final sole = isFar ? _farGold : _gold;
  return _shape(
        'M-19,-8 L17,-8 C20,4 34,8 46,13 C54,17 54,26 52,30 L-21,30 '
        'C-24,16 -22,4 -19,-8Z',
        isFar ? _farShoe : _shirt,
      ) +
      _shape(
        'M-23,22 L54,22 C56,30 54,34 50,34 L-20,34 C-25,34 -25,28 -23,22Z',
        sole,
        line: 4,
      ) +
      _line('M15,2 L24,-2 M22,9 L31,4', sole, 4);
}

final String heelOfShoe =
    _shape('M-16,-8 H16 L19,24 H-19Z', _shirt) +
    _line('M0,4 V14', _farGold, 2.5) +
    _shape('M-21,20 H21 V31 H-21Z', _gold, line: 4);

final String soleOfShoe =
    _shape('M-16,-8 H16 L19,20 H-19Z', _shirt) +
    _shape(
      'M-20,6 C-20,2 20,2 20,6 L21,27 C21,31 -21,31 -21,27Z',
      _gold,
      line: 4,
    ) +
    _line('M-10,13 H10 M-10,20 H10', _farGold, 3);

final String toeOfShoe =
    _shape('M-16,-8 H16 C22,4 24,14 24,24 H-24 C-24,14 -22,4 -16,-8Z', _shirt) +
    _line('M-7,1 L7,3 M-8,9 L8,11', _gold, 3.5) +
    _shape('M-25,19 C-10,15 10,15 25,19 V32 H-25Z', _gold, line: 4);

final String backSeat = _outlined(
  'M-44,-30 C-50,0 -46,30 -26,34 C-10,36 -4,30 0,26 C4,30 10,36 26,34 '
  'C46,30 50,0 44,-30',
  _jeans,
  _patch('M-60,-40 H-30 C-38,0 -34,24 -20,40 H-60Z', _jeansShade) +
      _line('M0,-30 V28', _ink, 4) +
      _line(
        'M-32,-6 V8 L-22,14 L-12,8 V-6 M12,-6 V8 L22,14 L32,8 V-6',
        _jeansShade,
        2.5,
      ),
);

final String backDiagonalSeat = _outlined(
  'M-48,-30 C-56,2 -48,32 -26,34 C-12,36 -6,30 -4,26 C4,34 30,30 38,8 '
  'L40,-30',
  _jeans,
  _patch('M-64,-40 H-34 C-42,0 -36,24 -22,40 H-64Z', _jeansShade) +
      _line('M-6,-30 C-8,0 -6,16 -4,28', _ink, 4) +
      _line('M4,-6 V8 L13,14 L23,8 V-6', _jeansShade, 2.5),
);

const String _jacketFromBehind =
    'M-50,-146 C-36,-163 36,-163 50,-146 C57,-110 58,-50 57,0 '
    'C30,10 -30,10 -57,0 C-58,-50 -57,-110 -50,-146';

final String _hemBand =
    _patch('M-80,-10 H80 V20 H-80Z', _hem) +
    _line(
      'M-46,-7 V8 M-34,-7 V10 M-22,-7 V11 M-10,-7 V12 M2,-7 V12 M14,-7 V12 '
      'M26,-7 V11 M38,-7 V10 M49,-7 V8',
      _hemRib,
      3,
    );

final String backTorso =
    _shape('M-22,-166 H22 L25,-150 H-25Z', _shirt, line: 4) +
    _outlined(
      _jacketFromBehind,
      _jacket,
      _patch('M-70,-170 H-44 C-50,-90 -48,-40 -46,20 H-70Z', _jacketShade) +
          _hemBand +
          _strap('M-33,-164 L-26,-120') +
          _strap('M33,-164 L26,-120'),
    ) +
    _line('M-13,-132 C-13,-152 13,-152 13,-132', _ink, 13) +
    _line('M-13,-132 C-13,-152 13,-152 13,-132', _pack, 6) +
    _outlined(
      'M-47,-22 C-49,-60 -47,-90 -42,-108 C-32,-132 -15,-138 0,-138 '
      'C15,-138 32,-132 42,-108 C47,-90 49,-60 47,-22 '
      'C46,-14 40,-12 30,-12 H-30 C-40,-12 -46,-14 -47,-22',
      _pack,
      _patch('M-60,-150 H-32 C-42,-100 -40,-50 -38,0 H-60Z', _packShade),
    ) +
    _outlined(
      'M-35,-26 C-37,-46 -36,-58 -32,-66 C-22,-77 22,-77 32,-66 '
      'C36,-58 37,-46 35,-26 C35,-20 32,-18 26,-18 H-26 '
      'C-32,-18 -35,-20 -35,-26',
      _pack,
      _patch('M-40,-80 H-27 C-31,-50 -30,-30 -28,0 H-40Z', _packShade),
      line: 4,
    ) +
    _shape('M30,-101 H37 V-86 H30Z', _gold, line: 2.5) +
    _shape('M-31,-61 H-25 V-50 H-31Z', _gold, line: 2.5) +
    _roundBadge(0, -43, 12.5);

String _roundBadge(double x, double y, double across) =>
    '<ellipse cx="$x" cy="$y" rx="$across" ry="12.5" fill="$_gold" '
    'stroke="$_ink" stroke-width="4"/>';

final String backDiagonalTorso =
    _shape('M-30,-166 H12 L16,-150 H-32Z', _shirt, line: 4) +
    _outlined(
      'M-54,-140 C-42,-160 30,-164 44,-150 C56,-120 56,-50 52,0 '
      'C30,10 -30,10 -57,0 C-58,-50 -58,-110 -54,-140',
      _jacket,
      _hemBand + _strap('M24,-164 C18,-150 10,-140 4,-120'),
    ) +
    _line('M-46,-132 C-44,-152 -22,-152 -20,-132', _ink, 13) +
    _line('M-46,-132 C-44,-152 -22,-152 -20,-132', _pack, 6) +
    _outlined(
      'M-40,-138 C0,-142 20,-122 20,-90 L20,-30 C18,-18 6,-14 -20,-13',
      _pack,
      _patch('M-40,-57 L30,-54 V0 H-40Z', _packShade) +
          _line('M-20,-57 L30,-54', _ink, 4),
    ) +
    _outlined(
      'M-82,-25 C-82,-70 -80,-100 -72,-115 C-62,-134 -50,-138 -42,-138 '
      'C-25,-138 -12,-125 -11,-90 L-10,-28 C-10,-16 -16,-13 -25,-13 '
      'H-68 C-78,-13 -82,-17 -82,-25',
      _pack,
      _patch('M-90,-150 H-62 C-76,-100 -75,-50 -73,0 H-90Z', _packShade),
    ) +
    _outlined(
      'M-74,-26 C-75,-46 -74,-58 -70,-66 C-62,-78 -28,-78 -20,-66 '
      'C-15,-58 -14,-46 -14,-26 C-14,-20 -17,-18 -23,-18 H-65 '
      'C-71,-18 -74,-20 -74,-26',
      _pack,
      _patch('M-80,-80 H-65 C-69,-50 -68,-30 -66,0 H-80Z', _packShade),
      line: 4,
    ) +
    _shape('M-23,-101 H-17 V-86 H-23Z', _gold, line: 2.5) +
    _shape('M-69,-61 H-64 V-50 H-69Z', _gold, line: 2.5) +
    _roundBadge(-45, -43, 10);

final String frontPack = _outlined(
  'M-46,-140 C-46,-172 -24,-176 0,-176 C24,-176 46,-172 46,-140',
  _pack,
  '',
);

final String frontTorso =
    _outlined(
      _jacketFromBehind,
      _jacket,
      _patch('M-18,-175 H18 V20 H-18Z', _shirt) +
          _patch('M-18,-60 H18 V20 H-18Z', _shirtShade) +
          _shape('M-6,-146 H6 L10,-66 L0,-50 L-10,-66Z', _tie, line: 4) +
          _line('M-7,-116 L8,-104 M-8,-92 L9,-80', _gold, 5) +
          _patch('M-80,-10 H-18 V20 H-80Z M18,-10 H80 V20 H18Z', _hem) +
          _line(
            'M-46,-7 V8 M-34,-7 V10 M-25,-7 V11 M25,-7 V11 M34,-7 V10 '
            'M46,-7 V8',
            _hemRib,
            3,
          ) +
          _line('M-18,-160 V20 M18,-160 V20', _ink, 5) +
          _strap('M-32,-166 C-26,-130 -28,-100 -48,-78') +
          _strap('M32,-166 C26,-130 28,-100 48,-78'),
    ) +
    _shape('M-18,-168 L0,-146 L-8,-134 L-22,-152Z', _shirt, line: 4) +
    _shape('M18,-168 L0,-146 L8,-134 L22,-152Z', _shirt, line: 4);

String _packAtHisBack({required double left}) {
  final body =
      'M-52,-140 C${left - 4},-138 ${left - 8},-40 $left,-18 '
      'C${left + 8},-4 -50,-6 -40,-14 L-38,-140';
  return _outlined(
        body,
        _pack,
        _patch('M-120,-60 H${left + 10} V0 H-120Z', _packShade) +
            _line('M-110,-66 H-40', _ink, 4),
      ) +
      _line('M-70,-142 Q-62,-158 -50,-146', _ink, 6);
}

final String sidePack = _packAtHisBack(left: -96) + _roundBadge(-74, -38, 12);

final String frontDiagonalPack = _packAtHisBack(left: -78);

final String sideTorso =
    _outlined(
      'M-50,-146 C-34,-164 20,-168 40,-158 C54,-148 56,-120 54,-60 L52,2 '
      'C20,12 -26,12 -52,0 C-60,-50 -58,-110 -50,-146',
      _jacket,
      _patch('M4,-170 L40,-170 L42,20 L10,20Z', _shirt) +
          _patch('M4,-60 L42,-52 L42,20 L10,20Z', _shirtShade) +
          _patch(
            'M-70,-170 L-40,-150 C-46,-90 -40,-40 -34,20 L-70,20Z',
            _jacketShade,
          ) +
          _shape('M18,-146 L30,-146 L36,-66 L27,-50 L17,-66Z', _tie, line: 4) +
          _line('M18,-116 L34,-104 M18,-92 L35,-80', _gold, 5) +
          _line('M4,-160 L10,16 M42,-160 L44,16', _ink, 5) +
          _patch('M-70,-10 H9 V20 H-70Z M44,-10 H70 V20 H44Z', _hem) +
          _line(
            'M-48,-8 V10 M-36,-8 V12 M-24,-8 V12 M-12,-8 V12 M0,-8 V12',
            _hemRib,
            3,
          ) +
          _strap('M-30,-164 C-22,-130 -26,-80 -42,-50'),
    ) +
    _shape('M-4,-166 L14,-172 L18,-140 L4,-128Z', _shirt, line: 4) +
    _shape('M26,-168 L44,-160 L40,-132 L28,-142Z', _shirt, line: 4) +
    _shape('M-12,-186 L30,-186 L32,-152 L18,-142 L-10,-154Z', _farSkin);

final String frontDiagonalTorso = sideTorso;

String sideHead({required bool isBlinking}) =>
    _shape(
      'M-34,-84 C-60,-80 -64,-44 -54,-18 L-44,-4 L-34,-10 L-24,-50Z',
      _hair,
    ) +
    _outlined(
      'M-46,-40 C-48,-92 48,-96 54,-46 C57,-26 53,-10 45,4 '
      'C37,19 22,26 8,22 C-16,16 -40,-2 -46,-40',
      _skin,
      _patch('M-60,-60 C-34,-20 -12,14 26,30 L-60,40Z', _skinShade) +
          _dot(6, -3, 10, 5.5, _blush),
    ) +
    _shape('M-32,-30 C-48,-40 -54,-16 -42,-8 C-36,-4 -30,-6 -28,-12', _skin) +
    _line('M-42,-24 Q-36,-24 -37,-14', _ink, 3) +
    (isBlinking
        ? _line('M-4,-26 Q9,-20 22,-27 M31,-26 Q40,-20 49,-27', _ink, 4.5)
        : _eye('M-4,-25 C1,-38 15,-39 22,-29', 'C18,-17 2,-16 -4,-25', 13) +
              _eye(
                'M31,-25 C35,-37 44,-38 49,-29',
                'C46,-18 35,-16 31,-25',
                43,
              )) +
    _line('M-7,-46 Q6,-52 21,-47 M32,-48 Q41,-54 50,-52', _hair, 6) +
    _shape('M27,-18 C31,-13 38,-11 36,-5 C32,-1 25,-1 21,-4', _skin, line: 4) +
    placed(_plaster, const Point(28, -16), degrees: -14) +
    _line('M14,10 Q30,15 42,5 L46,1', _ink, 4.5) +
    _shape(
      'M-46,-30 C-58,-50 -58,-80 -38,-94 L-42,-104 L-22,-101 '
      'C-12,-112 6,-114 14,-110 L20,-118 L30,-106 C48,-102 62,-84 58,-54 '
      'L50,-64 L46,-52 L36,-66 L28,-52 L16,-67 L6,-52 L-4,-66 L-16,-50 '
      'L-24,-58 C-28,-48 -32,-42 -34,-32 L-40,-22Z',
      _hair,
    ) +
    _line(
      'M-38,-74 C-32,-88 -20,-94 -8,-95 M4,-98 C20,-100 36,-94 44,-80 '
      'M-14,-82 C-8,-86 0,-87 6,-86 M-42,-50 L-38,-60',
      _hairShine,
      3.5,
    );

/// Looking the way he goes.
String _eye(String lid, String under, double pupil) =>
    _outlined(
      '$lid $under',
      '#fbf6ea',
      _dot(pupil, -28, 7.2, 8, '#4b2c1c') +
          _dot(pupil, -28, 4, 4.5, _ink) +
          _dot(pupil + 2.5, -31, 2.2, 2.2, '#fff'),
      line: 2.5,
    ) +
    _line(lid, _ink, 4.5);

final String _plaster = _shape('M-11,-4 H11 V4 H-11Z', '#f7e8c6', line: 2);

String _earAt(double x) =>
    '<ellipse cx="$x" cy="-20" rx="7" ry="13" fill="$_skin" '
    'stroke="$_ink" stroke-width="5"/>';

final String backHead =
    _earAt(-54) +
    _earAt(54) +
    _shape(
      'M-42,-30 C-42,8 -25,22 0,22 C25,22 42,8 42,-30Z',
      _skinShade,
    ) +
    _shape(
      'M-44,-4 C-62,-34 -64,-74 -44,-97 C-35,-106 -22,-111 -13,-112 L-5,-121 '
      'L6,-112 L20,-111 L30,-116 L33,-105 C55,-95 63,-70 60,-45 '
      'C58,-25 54,-14 44,-4 L38,3 L32,-3 L27,12 L20,1 L13,14 L7,-1 '
      'L-1,13 L-7,0 L-13,15 L-20,1 L-26,10 L-32,-3 L-38,4Z',
      _hair,
    ) +
    _line(
      'M-42,-63 C-42,-85 -25,-98 -10,-101 M21,-98 C33,-92 42,-80 43,-63 '
      'M-2,-78 C2,-90 16,-86 14,-78 C13,-73 6,-73 6,-78 '
      'M-25,-45 L-34,-22 M2,-46 L0,-22 M27,-43 L35,-22',
      _hairShine,
      3.5,
    );

final String backDiagonalHead =
    _outlined(
      'M-38,-20 L-36,8 C-22,22 5,24 20,19 C42,6 53,-20 52,-52',
      _skin,
      _patch('M-50,-20 L10,-14 L4,30 H-50Z', _skinShade),
    ) +
    _shape(
      'M-36,4 L-38,-14 C-50,-34 -60,-62 -52,-82 C-46,-98 -30,-108 -20,-109 '
      'L-12,-117 L-5,-111 L10,-113 L17,-121 L26,-110 C48,-100 60,-80 '
      '60,-62 L66,-46 L57,-51 C54,-38 50,-30 46,-28 L38,-34 L18,-30 '
      'L24,-3 L16,10 L9,0 L1,13 L-6,0 L-15,14 L-22,0 L-30,10Z',
      _hair,
    ) +
    _shape('M22,-28 C30,-40 44,-30 40,-16 C37,-4 24,-4 20,-14', _skin) +
    _line('M28,-24 C34,-26 36,-18 31,-14', _ink, 3) +
    _line(
      'M-41,-63 C-41,-85 -25,-98 -10,-101 M19,-98 C31,-92 40,-82 42,-70 '
      'M-5,-78 C-1,-90 13,-86 11,-78 C10,-73 3,-73 3,-78 '
      'M-27,-45 L-35,-22 M-2,-46 L-4,-22',
      _hairShine,
      3.5,
    );

String frontHead({required bool isBlinking}) =>
    _earAt(-54) +
    _earAt(54) +
    _outlined(
      'M-48,-45 C-48,-5 -30,21 0,21 C30,21 48,-5 48,-45 C48,-90 -48,-90 '
      '-48,-45',
      _skin,
      _patch('M-60,-50 C-44,-20 -30,8 6,30 H-60Z', _skinShade) +
          _dot(-27, -2, 9, 5, _blush) +
          _dot(27, -2, 9, 5, _blush),
    ) +
    (isBlinking
        ? _line('M-32,-27 Q-20,-20 -8,-27 M8,-27 Q20,-20 32,-27', _ink, 4.5)
        : _eye(
                'M-32,-26 C-28,-38 -14,-38 -8,-28',
                'C-12,-17 -26,-16 -32,-26',
                -20,
              ) +
              _eye(
                'M8,-28 C14,-38 28,-38 32,-26',
                'C26,-16 12,-17 8,-28',
                19,
              )) +
    _line('M-34,-45 Q-22,-51 -9,-45 M9,-45 Q22,-51 34,-45', _hair, 6) +
    _line('M-5,-7 Q0,0 5,-7', _ink, 4) +
    placed(_plaster, const Point(0, -14), degrees: -7) +
    _line('M-13,8 Q2,16 14,6', _ink, 4.5) +
    _shape(
      'M-45,3 C-60,-25 -62,-70 -45,-92 C-40,-98 -34,-103 -31,-105 L-29,-114 '
      'L-14,-110 L0,-113 L5,-121 L14,-112 C45,-106 60,-80 59,-50 '
      'C58,-25 54,-8 47,2 L42,-12 L42,-48 L36,-62 L26,-47 L15,-62 '
      'L5,-47 L-8,-62 L-18,-47 L-28,-62 L-38,-46 L-42,-44 L-43,-12Z',
      _hair,
    ) +
    _line(
      'M-40,-74 C-34,-88 -24,-94 -10,-97 M6,-99 C20,-97 36,-90 43,-76 '
      'M-15,-84 C-9,-88 0,-89 7,-86',
      _hairShine,
      3.5,
    );
