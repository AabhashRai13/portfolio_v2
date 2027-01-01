import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:my_portfolio/core/services/tap_feedback.dart';
import 'package:my_portfolio/features/landing/domain/models/home_tile.dart';

/// Plays the tap sound and haptic tick, shifted by [pitch].
typedef TapFeedback = void Function({double pitch});

/// Everything the landing tiles decide: which one is hovered, focused or
/// pressed, and what a tap does. The grid only renders these answers.
///
/// Owned by the grid (built in `initState`, disposed in `dispose`). A tap
/// plays the tile's note, squishes it if a key rather than a finger pressed
/// it, and opens its page [openDelay] later, or straight away with
/// [reduceMotion].
class LandingGridViewModel extends ChangeNotifier {
  LandingGridViewModel({
    required this.onOpen,
    TapFeedback feedback = tapFeedback,
  }) : _feedback = feedback;

  /// The beat between a tap and its page: long enough to see the tile
  /// spring back from the press, short enough to read as instant.
  static const Duration openDelay = Duration(milliseconds: 120);

  /// How long a keyboard press, which has no pointer down or up, holds the
  /// tile squished.
  static const Duration keyPressHold = Duration(milliseconds: 90);

  /// How far a pressed tile sinks.
  static const double pressedScale = 0.95;

  /// Each tile plays the shared tap sound on its own note of a major
  /// pentatonic scale, falling from Work to Games as the screen reads, so
  /// the grid sounds like one instrument.
  static double pitchFor(HomeTile tile) {
    final semitones = switch (tile) {
      HomeTile.work => 7,
      HomeTile.about => 4,
      HomeTile.writing => 2,
      HomeTile.contact => 0,
      HomeTile.games => -3,
    };
    return math.pow(2, semitones / 12).toDouble();
  }

  /// Opens a tile's page. The grid keeps it current as its widget changes.
  ValueChanged<HomeTile> onOpen;

  /// Set from the platform's reduced-motion setting.
  bool reduceMotion = false;

  final TapFeedback _feedback;
  HomeTile? _hovered;
  HomeTile? _focused;
  HomeTile? _pressed;
  Timer? _open;
  Timer? _keyRelease;
  Offset? _downAt;
  bool _pointerPress = false;

  bool isActive(HomeTile tile) => tile == (_hovered ?? _focused);

  bool isFocused(HomeTile tile) => tile == _focused;

  /// A finger or mouse button is down on [tile], or a key just
  /// activated it.
  bool isPressed(HomeTile tile) => tile == _pressed;

  /// Hover or focus grows one tile and steps the rest back.
  double hoverScaleFor(HomeTile tile) {
    if (_hovered == null && _focused == null) return 1;
    return isActive(tile) ? 1.04 : 0.94;
  }

  /// The press squish, applied on top of [hoverScaleFor].
  double pressScaleFor(HomeTile tile) => isPressed(tile) ? pressedScale : 1;

  void setHovered(HomeTile tile, {required bool isHovered}) {
    if (!isHovered && _hovered != tile) return;
    final next = isHovered ? tile : null;
    if (_hovered == next) return;
    _hovered = next;
    notifyListeners();
  }

  void setFocused(HomeTile tile, {required bool isFocused}) {
    if (!isFocused && _focused != tile) return;
    final next = isFocused ? tile : null;
    if (_focused == next) return;
    _focused = next;
    notifyListeners();
  }

  /// Fed the raw pointer, not the tap gesture: inside the desktop phone the
  /// drag recogniser holds a tap back until the finger lifts, which would
  /// hide the squish on a quick click.
  void pointerDown(
    HomeTile tile, {
    required Offset position,
    required int buttons,
  }) {
    if (buttons != kPrimaryButton) return;
    _downAt = position;
    _pointerPress = true;
    _setPressed(tile, isPressed: true);
  }

  /// A press that moves past the touch slop is dragging the phone, not
  /// pressing a tile.
  void pointerMove(HomeTile tile, Offset position) {
    final downAt = _downAt;
    if (downAt != null && (position - downAt).distance > kTouchSlop) {
      pointerCancel(tile);
    }
  }

  void pointerUp(HomeTile tile) => _release(tile);

  /// The pointer left without a tap: a drag, or the system took it.
  void pointerCancel(HomeTile tile) {
    _pointerPress = false;
    _release(tile);
  }

  /// A tap, click, Enter or Space on [tile].
  void activate(HomeTile tile) {
    // One page per tap: ignore taps while the last one is on its way.
    if (_open?.isActive ?? false) return;
    _respondTo(tile);
    if (reduceMotion) {
      onOpen(tile);
      return;
    }
    _open = Timer(openDelay, () => onOpen(tile));
  }

  /// The same on a tile that is a link, which the browser opens without a
  /// beat. Tells whether a pointer pressed it, rather than a key.
  bool follow(HomeTile tile) {
    final byPointer = _pointerPress;
    _respondTo(tile);
    return byPointer;
  }

  void _respondTo(HomeTile tile) {
    _feedback(pitch: pitchFor(tile));
    if (!_pointerPress) {
      // A key: give it the same squish a finger gets.
      _setPressed(tile, isPressed: true);
      _keyRelease?.cancel();
      _keyRelease = Timer(keyPressHold, () => _release(tile));
    }
    _pointerPress = false;
  }

  void _release(HomeTile tile) {
    _downAt = null;
    _setPressed(tile, isPressed: false);
  }

  void _setPressed(HomeTile tile, {required bool isPressed}) {
    if (!isPressed && _pressed != tile) return;
    final next = isPressed ? tile : null;
    if (_pressed == next) return;
    _pressed = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _open?.cancel();
    _keyRelease?.cancel();
    super.dispose();
  }
}
