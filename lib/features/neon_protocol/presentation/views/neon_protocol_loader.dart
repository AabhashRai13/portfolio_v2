import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_game_view.dart'
    deferred as game;
import 'package:universal_html/html.dart' as html;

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
      if (download.hasError) return const _LoadFailure();
      if (download.connectionState != ConnectionState.done) {
        return const _LoadProgress();
      }
      return widget.builder?.call(context) ??
          game.NeonProtocolGameView(isPlaying: widget.isPlaying);
    },
  );
}

class _LoadProgress extends StatelessWidget {
  const _LoadProgress();

  @override
  Widget build(BuildContext context) => Center(
    child: CircularProgressIndicator(
      color: Theme.of(context).homePalette.textStrong,
      semanticsLabel: 'Loading the game',
    ),
  );
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure();

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).homePalette;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'The game could not load.',
            textAlign: TextAlign.center,
            style: SiteText.body(palette.textStrong),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => html.window.location.reload(),
            style: FilledButton.styleFrom(
              backgroundColor: palette.textStrong,
              foregroundColor: palette.sectionBackground,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Reload page'),
          ),
        ],
      ),
    );
  }
}
