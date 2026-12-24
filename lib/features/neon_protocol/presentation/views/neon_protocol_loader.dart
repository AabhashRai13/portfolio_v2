import 'package:flutter/material.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_game_view.dart'
    deferred as game;
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/game_load_status.dart';

/// Downloads the game the first time it is shown, so visitors who never play
/// do not pay for it.
class NeonProtocolLoader extends StatefulWidget {
  const NeonProtocolLoader({this.load, this.builder, super.key});

  final Future<void> Function()? load;
  final WidgetBuilder? builder;

  @override
  State<NeonProtocolLoader> createState() => _NeonProtocolLoaderState();
}

class _NeonProtocolLoaderState extends State<NeonProtocolLoader> {
  late final Future<void> _download = _load();

  Future<void> _load() async {
    try {
      await (widget.load ?? game.loadLibrary)();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Neon Protocol',
          context: ErrorDescription('while downloading the game'),
        ),
      );
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _download,
    builder: (context, download) {
      if (download.hasError) return const GameLoadFailure();
      if (download.connectionState != ConnectionState.done) {
        return const GameLoadProgress();
      }
      return widget.builder?.call(context) ?? game.NeonProtocolGameView();
    },
  );
}
