enum RenderDetail {
  low(rayCount: 240, floorRows: 90),
  medium(rayCount: 360, floorRows: 140),
  high(rayCount: 640, floorRows: 220),
  finest(rayCount: 640, floorRows: 220, glows: true);

  const RenderDetail({
    required this.rayCount,
    required this.floorRows,
    this.glows = false,
  });

  final int rayCount;
  final int floorRows;

  /// Whether what is bright glows, which takes drawing the world twice.
  final bool glows;
}
