import 'package:flutter/material.dart';
import 'package:my_portfolio/app/navigation/site_navigation.dart';
import 'package:my_portfolio/app/navigation/site_top_bar.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_loader.dart';

class NeonProtocolPage extends StatelessWidget {
  const NeonProtocolPage({super.key});

  static const double _maxWidth = 1080;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Theme.of(context).homePalette.sectionBackground,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: const Padding(
            padding: EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Column(
              children: [
                SiteTopBar(current: SiteSection.work),
                SizedBox(height: 16),
                Expanded(child: NeonProtocolLoader()),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
