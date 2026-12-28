import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/hunter_voices.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/billboard.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/free_places.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/level_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_text.dart';
import 'package:vector_math/vector_math.dart';

/// Writes what the hunters say over their heads. One who is out of sight is
/// quoted by name at the edge of the screen, and so is one whose line has to
/// move from over his head.
class LineRenderer {
  static const double _gapOverAlarm = 4;

  /// Radians from dead behind the player.
  static const double _rightBehindHim = 0.6;

  /// Longer lines are broken, to fit between the parts of the HUD.
  static const double _widest = 320;

  final Map<_Wording, _LaidOutLine> _laidOut = {};
  final Map<HunterProfile, _LineAtTheEdge> _atEdges = {};
  final List<Hunter> _speakers = [];
  final Map<Hunter, Rect> _overHeads = {};
  final FreePlaces _places = FreePlaces();

  /// Nothing is written over the areas that are [keptClear].
  void render(
    Canvas canvas,
    Size size,
    GameWorld world,
    CameraView camera,
    HunterVoices voices,
    double time, {
    Iterable<Rect> keptClear = const [],
  }) {
    _findSpeakers(world, voices, time);
    if (_speakers.isEmpty) return;
    _places.start(size, keptClear);
    _findOverHeads(world, camera, voices, time);
    for (final hunter in _speakers) {
      final overHead = _overHeads[hunter];
      if (overHead == null) continue;
      _places.take(overHead);
      _wordsOf(hunter, voices, time).paint(canvas, overHead.topLeft);
    }
    for (final hunter in _speakers) {
      if (_overHeads.containsKey(hunter)) continue;
      final text = _wordsOf(hunter, voices, time, isNamed: true);
      final wanted = _isInView(hunter, world, camera)
          ? _overHisHead(hunter, camera, text.size)
          : _atTheEdge(
              hunter,
              voices.lineOf(hunter.profile, at: time)!,
              world.player,
              text.size,
            );
      final place = _places.near(wanted);
      if (place == null) continue;
      _places.take(place);
      text.paint(canvas, place.topLeft);
    }
  }

  /// Always in the same order, so that stacked lines never swap places.
  void _findSpeakers(GameWorld world, HunterVoices voices, double time) {
    _speakers.clear();
    for (final hunter in world.hunters) {
      if (voices.lineOf(hunter.profile, at: time) == null) {
        _atEdges.remove(hunter.profile);
        continue;
      }
      if (world.isAwareOf(hunter)) _speakers.add(hunter);
    }
    if (_speakers.length < 2) return;
    _speakers.sort((a, b) => a.profile.index.compareTo(b.profile.index));
  }

  /// Leaves out both of two that would run into each other, because neither
  /// would then be seen to belong to a head.
  void _findOverHeads(
    GameWorld world,
    CameraView camera,
    HunterVoices voices,
    double time,
  ) {
    _overHeads.clear();
    for (final hunter in _speakers) {
      if (!_isInView(hunter, world, camera)) continue;
      final text = _wordsOf(hunter, voices, time);
      _overHeads[hunter] = _overHisHead(hunter, camera, text.size);
    }
    final hemmedIn = [
      for (final MapEntry(key: hunter, value: place) in _overHeads.entries)
        if (!_places.isFree(place) || _collidesWithAnother(place)) hunter,
    ];
    for (final hunter in hemmedIn) {
      _overHeads.remove(hunter);
    }
  }

  bool _collidesWithAnother(Rect place) => _overHeads.values.any(
    (other) => !identical(other, place) && FreePlaces.collide(other, place),
  );

  void dispose() {
    for (final line in _laidOut.values) {
      line.painter.dispose();
    }
    _laidOut.clear();
  }

  TextPainter _wordsOf(
    Hunter hunter,
    HunterVoices voices,
    double time, {
    bool isNamed = false,
  }) {
    final wording = (hunter: hunter.profile, isNamed: isNamed);
    final line = voices.lineOf(hunter.profile, at: time)!;
    final maxWidth = math.min(_widest, _places.width);
    final last = _laidOut[wording];
    if (last != null && last.line == line && last.maxWidth == maxWidth) {
      return last.painter;
    }
    last?.painter.dispose();
    final painter = _layOut(
      isNamed ? '${hunter.profile.fullName}: $line' : line,
      maxWidth: maxWidth,
    );
    _laidOut[wording] = (line: line, maxWidth: maxWidth, painter: painter);
    return painter;
  }

  static TextPainter _layOut(String words, {required double maxWidth}) =>
      TextPainter(
        text: TextSpan(
          text: words,
          style: GameText.pixel(GamePalette.chalk, shadow: true),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        textWidthBasis: TextWidthBasis.longestLine,
      )..layout(maxWidth: maxWidth);

  /// Whether the picture shows him. The eye is behind the player, and sees
  /// round corners that he does not.
  bool _isInView(Hunter hunter, GameWorld world, CameraView camera) {
    final (:depth, :screenX) = camera.project(
      hunter.position.x,
      hunter.position.y,
    );
    return depth >= nearestDepth &&
        _places.isAcross(screenX) &&
        hasLineOfSight(
          world.grid,
          Vector2(camera.x, camera.y),
          hunter.position,
        );
  }

  Rect _overHisHead(Hunter hunter, CameraView camera, Size text) {
    final (:depth, :screenX) = camera.project(
      hunter.position.x,
      hunter.position.y,
    );
    final alarmTop =
        camera.floorAt(depth) -
        LevelSprites.alarmTop * camera.focalLength / depth;
    return _places.inside(
      Offset(
        screenX - text.width / 2,
        alarmTop - _gapOverAlarm - text.height,
      ),
      text,
    );
  }

  Rect _atTheEdge(Hunter hunter, String line, Player player, Size text) =>
      _places.atTheEdge(text, isOnTheLeft: _isOnTheLeft(hunter, line, player));

  /// The side of somebody right behind the player would change with every
  /// small turn, so he keeps the one that his line was last on.
  bool _isOnTheLeft(Hunter hunter, String line, Player player) {
    final bearing = player.bearingOf(hunter.position - player.position);
    final isRightBehind = math.pi - bearing.abs() < _rightBehindHim;
    final last = _atEdges[hunter.profile];
    if (isRightBehind && last != null && last.line == line) {
      return last.isOnTheLeft;
    }
    final isOnTheLeft = bearing < 0;
    _atEdges[hunter.profile] = (line: line, isOnTheLeft: isOnTheLeft);
    return isOnTheLeft;
  }
}

typedef _Wording = ({HunterProfile hunter, bool isNamed});
typedef _LaidOutLine = ({String line, double maxWidth, TextPainter painter});
typedef _LineAtTheEdge = ({String line, bool isOnTheLeft});
