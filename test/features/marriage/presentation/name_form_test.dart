import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/core/resources/styles/theme.dart';
import 'package:my_portfolio/features/marriage/presentation/views/marriage_lobby_page.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/name_form.dart';

import '../../../helpers/site_test_harness.dart';
import '../marriage_fakes.dart';

void main() {
  Future<void> pressEnterOnName(WidgetTester tester, String name) async {
    await tester.enterText(find.byType(TextField), name);
    await tester.testTextInput.receiveAction(TextInputAction.go);
  }

  testWidgets('Enter does nothing while the form is busy', (tester) async {
    final submitted = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NameForm(
            initialName: '',
            action: 'Sit down',
            isBusy: true,
            onSubmit: submitted.add,
          ),
        ),
      ),
    );

    await pressEnterOnName(tester, 'Asha');

    expect(submitted, isEmpty);
  });

  testWidgets('Enter again while a table is opening opens no second one', (
    tester,
  ) async {
    await registerSiteFakes();
    setViewSize(tester, const Size(1200, 900));
    final table = FakeMarriageTable()..holdUp = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        theme: kLightTheme,
        home: MarriageLobbyPage(repository: table, guest: memoryGuest()),
      ),
    );

    await pressEnterOnName(tester, 'Asha');
    await tester.pump();
    // The field lets go of the keyboard on Enter, so a second Enter needs
    // the field tapped again first.
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pump();

    expect(table.asked, ['open Asha 4']);
  });
}
