import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/hunter_lines.dart';

/// Picks what each hunter says when he changes his mind, and remembers it
/// for as long as it is shown.
class HunterVoices {
  HunterVoices({math.Random? random}) : _random = random ?? math.Random();

  static const double secondsShown = 2.5;

  final math.Random _random;
  final Map<HunterProfile, ({String line, double since})> _spoken = {};
  final Map<(HunterProfile, HunterMoment), String> _lastLines = {};

  void hear(GameEvent event, {required double at}) {
    final hunter = event.hunter;
    final moment = momentOf(event);
    if (hunter == null || moment == null) return;
    if (HunterLines.of(hunter, moment).isEmpty) return;
    _spoken[hunter] = (line: _nextLine(hunter, moment), since: at);
  }

  String? lineOf(HunterProfile hunter, {required double at}) {
    final spoken = _spoken[hunter];
    if (spoken == null || at - spoken.since >= secondsShown) return null;
    return spoken.line;
  }

  void clear() => _spoken.clear();

  String _nextLine(HunterProfile hunter, HunterMoment moment) {
    final last = _lastLines[(hunter, moment)];
    final fresh = [
      for (final line in HunterLines.of(hunter, moment))
        if (line != last) line,
    ];
    return _lastLines[(hunter, moment)] = fresh[_random.nextInt(fresh.length)];
  }
}
