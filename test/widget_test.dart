import 'support/catalog_app.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'places a customized demo order and shows its status and history',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpCatalogApp(tester);
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Open cloud catalog'));
      await tester.tap(find.text('Open cloud catalog'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Majeed Huts'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Customize Chicken Biryani'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Half'));
      await tester.ensureVisible(find.byTooltip('Increase quantity'));
      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add to cart · Rs 340'));
      await tester.pumpAndSettle();
      expect(find.text('Rs 342'), findsOneWidget);

      await tester.tap(find.text('Proceed to checkout'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Place demo order'));
      await tester.pumpAndSettle();
      expect(find.text('Order placed!'), findsOneWidget);
      expect(find.text('Order #6768'), findsOneWidget);
      await tester.tap(find.text('Track order'));
      await tester.pumpAndSettle();
      expect(find.text('Order #6768'), findsOneWidget);
      expect(find.text('Ready for pickup'), findsOneWidget);

      await tester.tap(find.text('Orders'));
      await tester.pumpAndSettle();
      expect(find.text('Active orders'), findsOneWidget);
      expect(find.text('Order #6768'), findsOneWidget);
      expect(find.text('Order #412'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      final notifications = find.byType(SwitchListTile);
      expect(tester.widget<SwitchListTile>(notifications).value, isTrue);
      await tester.tap(notifications);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(notifications).value, isFalse);
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Abu Bakar');
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Abu Bakar'), findsOneWidget);
    },
  );

  testWidgets('previews every menu state and retries from an error', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCatalogApp(tester);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sign up'));
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Open cloud catalog'));
    await tester.tap(find.text('Open cloud catalog'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Majeed Huts'));
    await tester.pumpAndSettle();

    Future<void> preview(String label) async {
      await tester.tap(find.byTooltip('Preview menu states'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text(label));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    await preview('Empty');
    expect(find.text('No items right now'), findsOneWidget);
    await preview('Loading');
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await preview('Error');
    expect(find.text('Couldn’t load the menu'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    expect(find.text('Chai'), findsOneWidget);
  });

  testWidgets('searches and returns from the café menu on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCatalogApp(tester);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Open cloud catalog').hitTestable(),
      140,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Open cloud catalog'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search food or cafés'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open now'));
    await tester.pumpAndSettle();
    expect(find.text('Library Café'), findsNothing);
    await tester.enterText(find.byType(TextField), 'biryani');
    await tester.pumpAndSettle();
    expect(find.text('Bio Huts'), findsNothing);
    await tester.tap(find.text('Majeed Huts'));
    await tester.pumpAndSettle();
    expect(find.text('Chicken Biryani'), findsOneWidget);
    expect(find.text('Chai'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Search results'), findsOneWidget);
  });
}
