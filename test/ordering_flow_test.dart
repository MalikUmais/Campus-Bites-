import 'dart:async';
import 'dart:convert';

import 'package:campus_bites/app/router.dart';
import 'package:campus_bites/data/accounts.dart';
import 'package:campus_bites/data/cafe_catalog.dart';
import 'package:campus_bites/data/campus_api.dart';
import 'package:campus_bites/data/cart_repository.dart';
import 'package:campus_bites/data/local_store.dart';
import 'package:campus_bites/data/menu_repository.dart';
import 'package:campus_bites/data/mobile_alerts.dart';
import 'package:campus_bites/data/orders.dart';
import 'package:campus_bites/domain/account_access.dart';
import 'package:campus_bites/main.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/native.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'support/memory_cafe_repository.dart';

const tea = CartLine('tea', 'Green tea', 'Regular', 15000, 2, 'No sugar');
const orderId = '8742e5c2-1277-4f7f-b263-9db636bae12f';
const menu = {
  'cafeId': 'MH',
  'version': '2026-12-20',
  'items': [
    {
      'id': 'tea',
      'name': 'Green tea',
      'category': 'Drinks',
      'description': '',
      'available': true,
      'published': true,
      'portions': [
        {'name': 'Regular', 'priceMinor': 15000},
        {'name': 'Large', 'priceMinor': 20000},
      ],
    },
  ],
};

CampusOrder fixture(OrderStatus status) {
  final time = Timestamp.fromDate(DateTime(2026, 12, 20, 11, 0));
  return CampusOrder.fromData(orderId, {
    'cafeId': 'MH',
    'cafeName': 'Majeed Huts',
    'location': 'Near the basketball ground',
    'pickupAt': time,
    'totalMinor': 30000,
    'status': status.name,
    'lines': [tea.toJson()],
    for (final step in OrderStatus.values)
      if (step.index <= status.index) '${step.name}At': time,
  });
}

CampusApi api(MockClient client) =>
    CampusApi(client, 'https://campus.test', () async => 'fixture');

class WidgetCart implements CartRepository {
  final updates = StreamController<Cart?>.broadcast();
  Cart? current;

  @override
  Future<Cart?> read() async => current;

  @override
  Stream<Cart?> watch() => Stream.multi((listener) {
    final subscription = updates.stream.listen(listener.add);
    listener.add(current);
    listener.onCancel = subscription.cancel;
  });

  @override
  Future<void> add(
    String cafeId,
    String cafeName,
    CartLine line, {
    String? replaceCafe,
  }) async {
    current = Cart(cafeId, cafeName, [line]);
    updates.add(current);
  }

  @override
  Future<String> place(Cart displayed, int delay) async {
    current = null;
    updates.add(null);
    return orderId;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('keeps the last valid menu across repository instances and drops an unpublished café', () async {
    final store = LocalStore(NativeDatabase.memory());
    addTearDown(store.close);
    var response = http.Response(jsonEncode(menu), 200);
    final campus = api(MockClient((_) async => response));
    final live = await MenuRepository(campus, store).load('MH');
    expect(live.cachedAt, isNull);
    expect(live.snapshot.items.single.portions.last.priceMinor, 20000);

    for (final invalid in [
      {'cafeId': 'other', 'version': 'bad', 'items': []},
      {
        ...menu,
        'items': [...menu['items'] as List, ...menu['items'] as List],
      },
      {
        ...menu,
        'items': [
          {'name': 'invalid'},
        ],
      },
    ]) {
      response = http.Response(jsonEncode(invalid), 200);
      final cached = await MenuRepository(campus, store).load('MH');
      expect(cached.cachedAt, isNotNull);
      expect(cached.snapshot, live.snapshot);
    }
    response = http.Response(
      '{"code":"cafe_unavailable","message":"Unavailable"}',
      404,
    );
    await expectLater(
      MenuRepository(campus, store).load('MH'),
      throwsA(isA<ApiException>()),
    );
    expect(await store.read('menu:MH'), isNull);
    response = http.Response('{"code":"unavailable","message":"Offline"}', 503);
    await expectLater(
      MenuRepository(campus, store).load('MH'),
      throwsA(isA<ApiException>()),
    );
  });

  test('scopes carts by account and retries an ambiguous order with the same payload', () async {
    final store = LocalStore(NativeDatabase.memory());
    addTearDown(store.close);
    final calls = <String>[];
    final campus = api(
      MockClient((request) async {
        calls.add(request.body);
        return calls.length == 1
            ? http.Response('{"code":"unavailable","message":"Try again"}', 503)
            : http.Response('{"orderId":"$orderId"}', 200);
      }),
    );
    final alice = CartRepository(store, campus, 'alice');
    final bob = CartRepository(store, campus, 'bob');
    await alice.add('MH', 'Majeed Huts', tea);
    expect(await bob.read(), isNull);
    await expectLater(
      alice.add('BH', 'Bio Huts', tea),
      throwsA(isA<ApiException>()),
    );
    await alice.add('BH', 'Bio Huts', tea, replaceCafe: 'MH');
    await alice.add('BH', 'Bio Huts', tea);
    final current = (await alice.read())!;
    expect(current.cafeId, 'BH');
    expect(current.total, 60000);
    await alice.change(current, tea, 3);
    final displayed = (await alice.read())!;
    expect(displayed.total, 45000);
    await expectLater(alice.place(displayed, 15), throwsA(isA<ApiException>()));
    final pending = (await CartRepository(store, campus, 'alice').read())!;
    expect(pending.requestId, isNotEmpty);
    await expectLater(alice.change(pending, tea, 0), throwsA(pendingCheckout));
    expect(await alice.place(pending, 30), orderId);
    expect(calls[0], calls[1]);
    expect(jsonDecode(calls[1])['pickupDelay'], 15);
    expect(await alice.read(), isNull);
  });

  test(
    'refreshes current prices after a definitive checkout rejection',
    () async {
      final store = LocalStore(NativeDatabase.memory());
      addTearDown(store.close);
      final campus = api(
        MockClient(
          (request) async => request.method == 'GET'
              ? http.Response(jsonEncode(menu), 200)
              : http.Response(
                  '{"code":"price_changed","message":"Review prices"}',
                  409,
                ),
        ),
      );
      final cart = CartRepository(store, campus, 'alice');
      await cart.add('MH', 'Majeed Huts', tea);
      await cart.add(
        'MH',
        'Majeed Huts',
        const CartLine('gone', 'Gone', 'Regular', 1000, 1, ''),
      );
      final before = (await cart.read())!;
      await expectLater(cart.place(before, 0), throwsA(isA<ApiException>()));
      expect((await cart.read())!.requestId, isNull);
      expect(await cart.refreshPrices(before), 1);
      expect((await cart.read())!.total, 30000);
    },
  );

  test('extracts only well formed notification destinations', () {
    expect(
      alertLink(
        const RemoteMessage(data: {'orderId': orderId, 'ownerUid': 'customer'}),
      ),
      (uid: 'customer', orderId: orderId),
    );
    expect(
      alertLink(const RemoteMessage(data: {'orderId': 'unavailable'})),
      isNull,
    );
    expect(alertLink(null), isNull);
  });

  for (final width in [360.0, 600.0, 1000.0]) {
    testWidgets(
      'customer checkout, history, and manual pickup at ${width.toInt()} px',
      (tester) async {
        tester.view.physicalSize = Size(width, 820);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final cart = WidgetCart();
        final cafes = MemoryCafeRepository();
        final status = ValueNotifier(OrderStatus.ready);
        final mock = api(
          MockClient((request) async {
            if (request.url.path.endsWith('/collect')) {
              expect(jsonDecode(request.body)['code'], 'pickup-code');
              status.value = OrderStatus.collected;
            }
            return http.Response('{"orderId":"$orderId"}', 200);
          }),
        );
        addTearDown(cart.updates.close);
        addTearDown(cafes.dispose);
        addTearDown(status.dispose);
        final container = ProviderContainer(
          overrides: [
            accessProvider.overrideWith(
              (_) => Stream.value(const AccountAccess()),
            ),
            cafeRepositoryProvider.overrideWith((_) async => cafes),
            campusApiProvider.overrideWithValue(mock),
            cartRepositoryProvider.overrideWith((_, _) => cart),
            menuProvider.overrideWith(
              (_, id) async =>
                  (snapshot: MenuRepository.decode(menu, id), cachedAt: null),
            ),
            orderProvider.overrideWith((ref, id) async* {
              yield fixture(status.value);
              // The service test covers Firestore streaming. Refresh explicitly here.
            }),
            orderListProvider.overrideWith(
              (_, _) => Stream.value([fixture(OrderStatus.ready)]),
            ),
          ],
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const CampusBitesApp(),
          ),
        );
        await tester.pumpAndSettle();
        final router = GoRouter.of(tester.element(find.text('Search cafés')));
        router.pushNamed(
          AppRoute.item.name,
          pathParameters: {'cafeId': 'MH', 'itemId': 'tea'},
        );
        await tester.pumpAndSettle();
        expect(find.text('Green tea'), findsOneWidget);
        await tester.tap(find.byTooltip('Increase quantity'));
        final add = find.textContaining('Add to cart');
        await tester.ensureVisible(add);
        await tester.tap(add);
        await tester.pumpAndSettle();
        expect(find.text('2 × Green tea · Regular'), findsOneWidget);
        await tester.tap(find.text('Continue to checkout'));
        await tester.pumpAndSettle();
        expect(find.text('Pay at pickup'), findsOneWidget);
        await tester.ensureVisible(find.text('Place order'));
        await tester.tap(find.text('Place order'));
        await tester.pumpAndSettle();
        expect(find.text('Order confirmed'), findsOneWidget);
        final enter = find.text('Enter pickup code');
        await tester.ensureVisible(enter);
        await tester.tap(enter);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, 'PICKUP-CODE');
        await tester.tap(find.text('Confirm pickup'));
        await tester.pumpAndSettle();
        expect(status.value, OrderStatus.collected);
        container.invalidate(orderProvider(orderId));
        await tester.pumpAndSettle();
        final history = find.text('My orders');
        await tester.ensureVisible(history);
        await tester.tap(history);
        await tester.pumpAndSettle();
        expect(find.text('Majeed Huts'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('hut staff can present the pickup QR from the order queue', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cafes = MemoryCafeRepository();
    addTearDown(cafes.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accessProvider.overrideWith(
            (_) => Stream.value(const AccountAccess(hutId: 'MH')),
          ),
          cafeRepositoryProvider.overrideWith((_) async => cafes),
          orderListProvider.overrideWith(
            (_, _) => Stream.value([fixture(OrderStatus.ready)]),
          ),
          orderProvider.overrideWith(
            (_, _) => Stream.value(fixture(OrderStatus.ready)),
          ),
          campusApiProvider.overrideWithValue(
            api(
              MockClient((request) async {
                expect(request.url.path, '/v1/orders/$orderId/pickup-code');
                return http.Response(
                  '{"code":"pickup-code","expiresAt":"2026-12-20T11:05:00Z"}',
                  200,
                );
              }),
            ),
          ),
        ],
        child: const CampusBitesApp(),
      ),
    );
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.text('Search cafés')));
    router.pushNamed(AppRoute.hutOrders.name, pathParameters: {'cafeId': 'MH'});
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('2 items'));
    await tester.pumpAndSettle();
    expect(find.text('Enter pickup code'), findsNothing);
    final button = find.text('Show pickup QR');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('pickup-code'), findsOneWidget);
  });

  testWidgets(
    'super admin can edit portions and receives validation feedback',
    (tester) async {
      tester.view.physicalSize = const Size(360, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final cafes = MemoryCafeRepository();
      addTearDown(cafes.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accessProvider.overrideWith(
              (_) => Stream.value(const AccountAccess(admin: true)),
            ),
            cafeRepositoryProvider.overrideWith((_) async => cafes),
            adminMenuProvider.overrideWith(
              (_, _) => Stream.value(MenuRepository.decode(menu, 'MH').items),
            ),
          ],
          child: const CampusBitesApp(),
        ),
      );
      await tester.pumpAndSettle();
      final router = GoRouter.of(tester.element(find.text('Search cafés')));
      router.pushNamed(
        AppRoute.manageMenu.name,
        pathParameters: {'cafeId': 'MH'},
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Green tea'));
      await tester.pumpAndSettle();
      expect(find.text('Edit menu item'), findsOneWidget);
      expect(find.text('200.00'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add menu item'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save item'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Enter a unique name and a valid PKR price for each portion.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
