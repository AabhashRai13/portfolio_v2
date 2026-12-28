import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';

/// The detail that the device keeps up with: the most at first, and a level
/// less after each stretch of play in which most frames came late.
class AutoDetail {
  static const double _lateFrameSeconds = 1 / 45;
  static const int _framesInStretch = 90;

  RenderDetail _detail = RenderDetail.finest;
  int _frames = 0;
  int _lateFrames = 0;

  RenderDetail get detail => _detail;

  void frameTook(double seconds) {
    _frames++;
    if (seconds > _lateFrameSeconds) _lateFrames++;
    if (_frames < _framesInStretch) return;
    if (_lateFrames > _framesInStretch / 2) _giveUpALevel();
    _frames = 0;
    _lateFrames = 0;
  }

  void _giveUpALevel() =>
      _detail = RenderDetail.values[math.max(0, _detail.index - 1)];
}
