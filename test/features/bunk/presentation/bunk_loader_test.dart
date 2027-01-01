import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/bunk/presentation/views/bunk_loader.dart';

void main() {
  testWidgets('shows progress until the game has downloaded', (tester) async {
    final download = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: BunkLoader(
          load: () => download.future,
          builder: (_) => const Text('the game'),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('the game'), findsNothing);

    download.complete();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('the game'), findsOneWidget);
  });

  testWidgets('a failed download offers a reload', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BunkLoader(
          load: () async => throw StateError('stale part file'),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isStateError);
    expect(find.text('The game could not load.'), findsOneWidget);
    expect(find.text('Reload page'), findsOneWidget);
  });
}
