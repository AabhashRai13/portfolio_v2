import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/hunter_sprites.dart';

import '../../helpers/served_assets.dart';

void main() {
  const playerSheets = 2;
  final sheetsFromEachSide = HunterProfile.values.length + playerSheets;

  testWidgets('every walk sheet is asked for before any has come', (
    tester,
  ) async {
    final asked = <String>[];
    serveAssets(onRequest: asked.add);
    await tester.runAsync(() async {
      final painting = GameArt.paint();
      expect(
        asked.where(isWalkSheet),
        hasLength(sheetsFromEachSide * WalkerView.values.length),
      );
      (await painting).dispose();
    });
  });

  testWidgets('one sheet that cannot load fails the lot', (tester) async {
    serveAssets(missing: (asset) => asset.endsWith('moose_back.png'));
    await tester.runAsync(
      () => expectLater(GameArt.paint(), throwsFlutterError),
    );
  });
}
