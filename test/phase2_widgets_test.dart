import 'package:campus_bites/app/account_gate.dart';
import 'package:campus_bites/domain/account_access.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/catalog_app.dart';

void main() {
  for (final (role, expected) in [
    (const AccountAccess(admin: true), findsOneWidget),
    (const AccountAccess(hutId: 'MH'), findsNothing),
    (const AccountAccess(), findsNothing),
  ]) {
    testWidgets('account ID visibility for admin=${role.admin}, hut=${role.hutId}', (tester) async {
      await pumpCatalogApp(tester, access: role);
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Account ID:'), expected);
    });
  }

  testWidgets('offers customer signup and login-only staff portals', (tester) async {
    await tester.pumpWidget(AccountGate(
      userChanges: Stream<User?>.value(null),
      signedIn: (_) => throw StateError('Unexpected signed-in state'),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Customer login'), findsOneWidget);
    for (final portal in ['Hut staff login', 'Super admin login']) {
      await tester.tap(find.text(portal));
      await tester.pumpAndSettle();
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.text('Sign up'), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Create customer account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
  });

  testWidgets('searches live catalogue fields and opens matching details', (tester) async {
    await pumpCatalogApp(tester);
    await tester.tap(find.text('Search cafés'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open now'));
    await tester.enterText(find.byType(TextField), 'basketball');
    await tester.pumpAndSettle();
    expect(find.text('Bio Huts'), findsNothing);
    await tester.tap(find.text('Majeed Huts'));
    await tester.pumpAndSettle();
    expect(find.text('Near the basketball ground'), findsOneWidget);
    expect(find.byTooltip('Preview menu states'), findsNothing);
  });

  testWidgets('operator controls appear only on the assigned hut', (tester) async {
    await pumpCatalogApp(tester, access: const AccountAccess(hutId: 'MH'));
    expect(find.text('Add café'), findsNothing);
    await tester.tap(find.text('My assigned hut'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Café actions'));
    await tester.pumpAndSettle();
    expect(find.text('Delete café'), findsNothing);
    await tester.tap(find.text('Change availability'));
    await tester.pumpAndSettle();
    expect(find.text('Published to customers'), findsNothing);
    expect(find.widgetWithText(SwitchListTile, 'Open for pickup'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bio Huts'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Café actions'), findsNothing);
  });
}
