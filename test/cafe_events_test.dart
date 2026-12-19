import 'support/catalog_app.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'validates, opens, edits, favorites, deletes and restores a café',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpCatalogApp(tester);
      await tap(tester, find.text('Get started'));
      await tap(tester, find.text('Open cloud catalog'));
      await tap(tester, find.text('Add café'));
      await tap(tester, find.text('Save'));
      expect(find.text('Enter a café name'), findsOneWidget);
      expect(find.text('Enter a campus location'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        '  Student Centre  ',
      );
      await tester.enterText(find.byType(TextFormField).last, 'East courtyard');
      await tap(tester, find.text('Open for pickup'));
      await tap(tester, find.text('Save'));
      expect(find.text('Student Centre'), findsOneWidget);
      expect(find.text('Saved'), findsOneWidget);

      await tap(tester, find.byTooltip('Favorite Student Centre'));
      expect(
        find.byTooltip('Remove Student Centre from favorites'),
        findsOneWidget,
      );
      final search = find.text('Search food or cafés');
      await tester.scrollUntilVisible(
        search,
        -140,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(tester, search);
      await tap(tester, find.text('Favorites'));
      expect(find.text('Student Centre'), findsOneWidget);
      expect(find.text('Majeed Huts'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tap(tester, find.text('Student Centre'));
      expect(find.textContaining('East courtyard'), findsOneWidget);
      expect(find.text('Chai'), findsNothing);
      await tap(tester, find.byTooltip('Café actions'));
      await tap(tester, find.text('Edit café'));
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller!
            .text,
        'Student Centre',
      );
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
      await tap(tester, find.text('Open for pickup'));
      await tester.enterText(
        find.byType(TextFormField).first,
        'Student Commons',
      );
      await tap(tester, find.text('Save'));
      expect(find.text('Student Commons'), findsOneWidget);
      await tap(tester, find.byTooltip('Café actions'));
      await tap(tester, find.text('Edit café'));
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tap(tester, find.byTooltip('Café actions'));
      await tap(tester, find.text('Delete café'));
      await tap(tester, find.text('Cancel'));
      expect(find.textContaining('East courtyard'), findsOneWidget);
      await tap(tester, find.byTooltip('Café actions'));
      await tap(tester, find.text('Delete café'));
      await tap(tester, find.text('Delete'));
      expect(find.text('Student Commons'), findsNothing);
      await tap(tester, find.text('Undo'));
      expect(find.text('Student Commons'), findsOneWidget);
      expect(
        find.byTooltip('Remove Student Commons from favorites'),
        findsOneWidget,
      );

      final card = find.byKey(const ValueKey('delete-cafe-1'));
      await tester.ensureVisible(card);
      await tester.drag(card, const Offset(-290, 0));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Delete'));
      expect(find.text('Student Commons'), findsNothing);
      await tap(tester, find.text('Undo'));
      expect(find.text('Student Commons'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await pumpCatalogApp(tester);
      await tap(tester, find.text('Get started'));
      await tap(tester, find.text('Open cloud catalog'));
      expect(find.text('Student Commons'), findsNothing);
      expect(find.text('Majeed Huts'), findsOneWidget);
    },
  );
}
