import 'dart:typed_data';
import 'dart:ui';

/// Textured quads collected into reused buffers and drawn in one call.
class QuadBatch {
  QuadBatch(this.capacity)
    : assert(capacity * 4 <= 0x10000, 'Indices are 16-bit'),
      _positions = Float32List(capacity * 8),
      _textureCoordinates = Float32List(capacity * 8),
      _colors = Int32List(capacity * 4),
      _indices = _twoTrianglesPerQuad(capacity);

  final int capacity;
  final Float32List _positions;
  final Float32List _textureCoordinates;
  final Int32List _colors;
  final Uint16List _indices;
  int _count = 0;

  bool get isFull => _count == capacity;

  /// With [alongRow] both texture coordinates run from left to right, as on a
  /// floor row, and [uDown] and [vDown] shift them from the top edge to the
  /// bottom one; otherwise u runs across and v runs down. [color] multiplies
  /// the texture and blends into [rightColor] when one is given.
  void add(
    double left,
    double top,
    double right,
    double bottom, {
    required double u0,
    required double v0,
    required double u1,
    required double v1,
    required int color,
    int? rightColor,
    bool alongRow = false,
    double uDown = 0,
    double vDown = 0,
  }) {
    assert(_count < capacity, 'The batch is full');
    assert(
      alongRow || (uDown == 0 && vDown == 0),
      'uDown and vDown only shift a row',
    );
    final corner = _count * 8;
    _positions
      ..[corner] = left
      ..[corner + 1] = top
      ..[corner + 2] = right
      ..[corner + 3] = top
      ..[corner + 4] = right
      ..[corner + 5] = bottom
      ..[corner + 6] = left
      ..[corner + 7] = bottom;
    _textureCoordinates
      ..[corner] = u0
      ..[corner + 1] = v0
      ..[corner + 2] = u1
      ..[corner + 3] = alongRow ? v1 : v0
      ..[corner + 4] = u1 + uDown
      ..[corner + 5] = v1 + vDown
      ..[corner + 6] = u0 + uDown
      ..[corner + 7] = alongRow ? v0 + vDown : v1;
    final vertex = _count * 4;
    _colors
      ..[vertex] = color
      ..[vertex + 1] = rightColor ?? color
      ..[vertex + 2] = rightColor ?? color
      ..[vertex + 3] = color;
    _count++;
  }

  /// [colorBlend] combines the texture, as the source, with the quad colours.
  /// The quads are forgotten afterwards unless they are told to [stay] for
  /// another pass.
  void draw(
    Canvas canvas,
    Paint paint, {
    BlendMode colorBlend = BlendMode.modulate,
    bool stay = false,
  }) {
    if (_count == 0) return;
    final vertices = Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_positions, 0, _count * 8),
      textureCoordinates: Float32List.sublistView(
        _textureCoordinates,
        0,
        _count * 8,
      ),
      colors: Int32List.sublistView(_colors, 0, _count * 4),
      indices: Uint16List.sublistView(_indices, 0, _count * 6),
    );
    canvas.drawVertices(vertices, colorBlend, paint);
    vertices.dispose();
    if (!stay) _count = 0;
  }

  static Uint16List _twoTrianglesPerQuad(int quads) {
    final indices = Uint16List(quads * 6);
    for (var quad = 0; quad < quads; quad++) {
      final corner = quad * 4;
      indices.setAll(quad * 6, [
        corner,
        corner + 1,
        corner + 2,
        corner,
        corner + 2,
        corner + 3,
      ]);
    }
    return indices;
  }
}
