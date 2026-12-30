enum AreaKind {
  hallway,
  hall,
  library,
  staffRoom,
  classroom,
  office,
  playground,
  yard,
  lawn,
  shed,
}

/// A named part of a level, as a rectangle of cells with its edges included.
class LevelArea {
  const LevelArea(
    this.name,
    this.kind, {
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final String name;
  final AreaKind kind;
  final int left;
  final int top;
  final int right;
  final int bottom;

  bool contains(int x, int y) =>
      x >= left && x <= right && y >= top && y <= bottom;
}
