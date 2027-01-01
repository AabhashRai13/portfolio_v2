import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// Finds room on the screen for a piece of writing, clear of whatever is
/// there already.
class FreePlaces {
  static const double _margin = 8;
  static const double _gap = 4;

  /// Added to the way down, so that two lines at about the same height always
  /// stack upwards instead of swapping places as their speakers walk.
  static const double _reluctanceToSink = 24;

  final List<Rect> _taken = [];

  /// Kept from one search to the next, because a line that has to move is
  /// placed afresh every frame.
  final List<double> _lefts = [];
  final List<double> _tops = [];
  Float64List _distances = Float64List(0);
  Size _screen = Size.zero;

  void start(Size screen, Iterable<Rect> taken) {
    _screen = screen;
    _taken
      ..clear()
      ..addAll(taken);
  }

  double get width => math.max(0, _screen.width - 2 * _margin);

  bool isAcross(double x) => x >= 0 && x <= _screen.width;

  void take(Rect place) => _taken.add(place);

  bool isFree(Rect place) =>
      _isFreeAt(place.left, place.top, place.width, place.height);

  /// Whether two pieces of writing would run into each other.
  static bool collide(Rect one, Rect other) =>
      one.inflate(_gap).overlaps(other);

  /// On whole pixels, where the letters are sharp.
  Rect inside(Offset place, Size size) =>
      Offset(
        _within(place.dx, _screen.width - size.width),
        _within(place.dy, _screen.height - size.height),
      ) &
      size;

  /// Halfway down one side of the screen.
  Rect atTheEdge(Size size, {required bool isOnTheLeft}) => inside(
    Offset(
      isOnTheLeft ? 0 : _screen.width,
      (_screen.height - size.height) / 2,
    ),
    size,
  );

  /// The free place that is nearest to [wanted], or nowhere if the screen is
  /// full.
  Rect? near(Rect wanted) => isFree(wanted) ? wanted : _nearestTo(wanted);

  static double _within(double start, double room) =>
      math.max(_margin, math.min(start, room - _margin)).roundToDouble();

  /// The nearest free place always touches something, so only the places that
  /// touch are looked at, the nearest first.
  Rect? _nearestTo(Rect wanted) {
    _findCandidates(wanted);
    while (true) {
      final nearest = _nearestCandidate();
      if (nearest == null) return null;
      final left = _lefts[nearest ~/ _tops.length];
      final top = _tops[nearest % _tops.length];
      if (_isFreeAt(left, top, wanted.width, wanted.height)) {
        return Offset(left, top) & wanted.size;
      }
      _distances[nearest] = double.infinity;
    }
  }

  /// Every one of the lefts goes with every one of the tops.
  void _findCandidates(Rect wanted) {
    final Rect(:left, :top, :width, :height) = wanted;
    _lefts.clear();
    _tops.clear();
    _addIfInside(_lefts, left, _screen.width - width);
    _addIfInside(_tops, top, _screen.height - height);
    for (var i = 0; i < _taken.length; i++) {
      final taken = _taken[i];
      final (before, after) = (taken.left - _gap - width, taken.right + _gap);
      final (above, below) = (taken.top - _gap - height, taken.bottom + _gap);
      _addIfInside(_lefts, before.floorToDouble(), _screen.width - width);
      _addIfInside(_lefts, after.ceilToDouble(), _screen.width - width);
      _addIfInside(_tops, above.floorToDouble(), _screen.height - height);
      _addIfInside(_tops, below.ceilToDouble(), _screen.height - height);
    }
    _measureCandidates(left, top);
  }

  static void _addIfInside(List<double> starts, double start, double room) {
    if (start >= _margin && start <= room - _margin) starts.add(start);
  }

  void _measureCandidates(double left, double top) {
    final count = _lefts.length * _tops.length;
    if (_distances.length < count) _distances = Float64List(count);
    for (var candidate = 0; candidate < count; candidate++) {
      final across = _lefts[candidate ~/ _tops.length] - left;
      final down = _tops[candidate % _tops.length] - top;
      _distances[candidate] =
          math.sqrt(across * across + down * down) +
          (down > 0 ? _reluctanceToSink : 0);
    }
  }

  int? _nearestCandidate() {
    int? nearest;
    var shortest = double.infinity;
    for (var i = 0; i < _lefts.length * _tops.length; i++) {
      if (_distances[i] >= shortest) continue;
      nearest = i;
      shortest = _distances[i];
    }
    return nearest;
  }

  /// As [collide] with each thing that is there, in plain numbers.
  bool _isFreeAt(double left, double top, double width, double height) {
    for (var i = 0; i < _taken.length; i++) {
      final taken = _taken[i];
      if (left < taken.right + _gap &&
          left + width > taken.left - _gap &&
          top < taken.bottom + _gap &&
          top + height > taken.top - _gap) {
        return false;
      }
    }
    return true;
  }
}
