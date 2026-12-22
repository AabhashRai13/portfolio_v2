import 'dart:math' as math;

class Door {
  Door(this.x, this.y);

  static const double _secondsToOpen = 0.5;
  static const double _secondsHeldOpen = 4;
  static const double _passableOpenness = 0.8;

  final int x;
  final int y;
  double openness = 0;

  bool _isOpening = false;
  double _secondsUnoccupied = 0;

  bool get isOpening => _isOpening;

  bool get isPassable => openness >= _passableOpenness;

  void open() {
    _isOpening = true;
    _secondsUnoccupied = 0;
  }

  void update(double dt, {required bool occupied}) {
    if (occupied && openness > 0) open();
    if (!_isOpening) {
      openness = math.max(0, openness - dt / _secondsToOpen);
    } else if (openness < 1) {
      openness = math.min(1, openness + dt / _secondsToOpen);
    } else if (!occupied) {
      _secondsUnoccupied += dt;
      _isOpening = _secondsUnoccupied < _secondsHeldOpen;
    }
  }
}
