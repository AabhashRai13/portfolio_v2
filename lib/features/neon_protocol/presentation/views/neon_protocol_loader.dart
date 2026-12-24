import 'package:flutter/material.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/load_error.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_game_view.dart'
    deferred as game;
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/game_load_status.dart';

/// Downloads the game the first time it is shown, so visitors who never play
/// do not pay for it.
class NeonProtocolLoader extends StatefulWidget {
  const NeonProtocolLoader({
    this.load,
    this.builder,
    this.isPlaying,
    super.key,
  });

  final Future<void> Function()? load;
  final WidgetBuilder? builder;

  /// Passed on to the game, which says whether a level is being played.
  final ValueNotifier<bool>? isPlaying;

  @override
  State<NeonProtocolLoader> createState() => _NeonProtocolLoaderState();
}

class _NeonProtocolLoaderState extends State<NeonProtocolLoader> {
  late final Future<void> _download = reportingErrors(
    widget.load ?? game.loadLibrary,
    during: 'while downloading the game',
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _download,
    builder: (context, download) {
      if (download.hasError) return const GameLoadFailure();
      if (download.connectionState != ConnectionState.done) {
        return const GameLoadProgress();
      }
      return widget.builder?.call(context) ??
          game.NeonProtocolGameView(isPlaying: widget.isPlaying);
    },
  );
}
