enum RenderDetail {
  low(rayCount: 240, floorRows: 90, maxParticles: 60),
  medium(rayCount: 360, floorRows: 140, maxParticles: 120),
  high(rayCount: 640, floorRows: 220, maxParticles: 200);

  const RenderDetail({
    required this.rayCount,
    required this.floorRows,
    required this.maxParticles,
  });

  final int rayCount;
  final int floorRows;
  final int maxParticles;
}
