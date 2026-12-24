enum RenderDetail {
  low(rayCount: 240, floorRows: 90),
  medium(rayCount: 360, floorRows: 140),
  high(rayCount: 640, floorRows: 220);

  const RenderDetail({required this.rayCount, required this.floorRows});

  final int rayCount;
  final int floorRows;
}
