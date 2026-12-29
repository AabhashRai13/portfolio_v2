import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';

/// The detail that the device keeps up with: the most at first, and less
/// after each stretch of play in which most frames came late.
class AutoDetail {
  static const double _lateFrameSeconds = 1 / 45;
  static const double _secondsInStretch = 1.5;

  /// At this pace, one level less would only be a stop on the way down.
  static const double _hopelessFrameSeconds = 1 / 24;

  RenderDetail _detail = RenderDetail.finest;
  double _seconds = 0;
  int _frames = 0;
  int _lateFrames = 0;

  RenderDetail get detail => _detail;

  void frameTook(double seconds) {
    _seconds += seconds;
    _frames++;
    if (seconds > _lateFrameSeconds) _lateFrames++;
    if (_seconds < _secondsInStretch) return;
    if (_lateFrames > _frames / 2) _giveUpDetail();
    _seconds = 0;
    _frames = 0;
    _lateFrames = 0;
  }

  void _giveUpDetail() {
    final isHopeless = _seconds / _frames > _hopelessFrameSeconds;
    final levels = isHopeless ? 2 : 1;
    _detail = RenderDetail.values[math.max(0, _detail.index - levels)];
  }
}
