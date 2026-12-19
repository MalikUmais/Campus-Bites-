import 'package:campus_bites/app/router.dart';
import 'package:campus_bites/data/demo_session.dart';
import 'package:campus_bites/data/sample_data.dart';

import 'support/catalog_app.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final width in [360.0, 600.0, 1000.0]) {
    testWidgets('lays out all routes at ${width.toInt()} px', (tester) async {
      tester.view.physicalSize = Size(width, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpCatalogApp(tester);
      final context = tester.element(find.text('Get started'));
      final router = GoRouter.of(context);
      final demo = context
          .getInheritedWidgetOfExactType<SessionScope>()!
          .notifier!;
      final cafe = sampleCafes.first;
      demo.add(cafe, menus[cafe.id]!.first, 'Full', '', 1);
      final order = demo.placeOrder('In about 15 min', 'Cash on pickup')!;
      demo.add(cafe, menus[cafe.id]!.first, 'Full', '', 1);

      final routes = [
        '/',
        '/login',
        '/sign-up',
        '/home',
        '/search',
        '/cafes/new',
        '/cafes/MH',
        '/cafes/MH/edit',
        '/cafes/LC',
        '/cafes/missing',
        '/cafes/MH/items/biryani',
        '/cafes/MH/items/missing',
        '/cart',
        '/checkout',
        '/orders/${order.id}/confirmation',
        '/orders/6767',
        '/orders',
        '/profile',
        '/profile/edit',
      ];
      for (final route in routes) {
        router.go(route);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: route);
      }
      router.go('/home');
      await tester.pumpAndSettle();
      final first = tester.getTopLeft(find.text('Majeed Huts'));
      final second = tester.getTopLeft(find.text('Bio Huts'));
      expect(first.dx == second.dx, width == 360);
    });
  }

  testWidgets('uses the dark palette with system dark mode', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpCatalogApp(tester);
    final router = GoRouter.of(tester.element(find.text('Get started')));
    router.goNamed(AppRoute.home.name);
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Majeed Huts'))).brightness,
      Brightness.dark,
    );
    expect(tester.takeException(), isNull);
  });
}
