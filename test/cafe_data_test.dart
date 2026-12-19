import 'dart:async';
import 'package:campus_bites/data/accounts.dart';
import 'package:campus_bites/domain/account_access.dart';

import 'package:campus_bites/app/router.dart';
import 'package:campus_bites/data/cafe.dart';
import 'package:campus_bites/data/cafe_catalog.dart';
import 'package:campus_bites/data/cafe_repository.dart';

import 'support/memory_cafe_repository.dart';

import 'package:campus_bites/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class _TestCafeRepository extends MemoryCafeRepository {
  _TestCafeRepository() : super(seed: const []);

  bool failFirstRead = true;
  bool failFirstAdd = true;
  Completer<void>? pendingAdd;

  @override
  Stream<List<Cafe>> watchAll() {
    if (failFirstRead) {
      failFirstRead = false;
      return Stream.error(
        const CafeDataException('Access denied for the test catalog.'),
      );
    }
    return super.watchAll();
  }

  @override
  Future<CafeWrite> add({
    required String name,
    required String location,
    required bool open,
    bool published = true,
    int minutes = 0,
  }) async {
    if (failFirstAdd) {
      failFirstAdd = false;
      throw const CafeDataException('Writes denied for the test catalog.');
    }
    await super.add(name: name, location: location, open: open, minutes: minutes);
    final pending = pendingAdd;
    return pending == null
        ? const CafeWrite.saved()
        : CafeWrite.pending(pending.future);
  }
}

void main() {
  testWidgets('Home handles loading, read errors, retry, and rejected saves', (
    tester,
  ) async {
    final repo = _TestCafeRepository();
    addTearDown(repo.dispose);
    final startup = Completer<CafeRepository>();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [accessProvider.overrideWith((ref)=>Stream.value(const AccountAccess(admin:true))),
          cafeRepositoryProvider.overrideWith((ref) => startup.future),
        ],
        child: const CampusBitesApp(),
      ),
    );
    final router = GoRouter.of(tester.element(find.text('Search cafés')));
    router.goNamed(AppRoute.home.name);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    startup.complete(repo);
    await tester.pumpAndSettle();
    expect(find.text('Could not load cafés'), findsOneWidget);
    expect(find.text('Access denied for the test catalog.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('No cafés yet. Tap Add café to add one.'), findsOneWidget);

    await tester.tap(find.text('Add café'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'Courtyard Coffee');
    await tester.enterText(fields.last, 'Main quad');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not save'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(fields.first).controller!.text,
      'Courtyard Coffee',
    );
    expect(
      tester.widget<TextFormField>(fields.last).controller!.text,
      'Main quad',
    );

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Courtyard Coffee'), findsOneWidget);
    expect(find.text('Saved'), findsOneWidget);
  });

  testWidgets('a locally applied write remains visible while waiting to sync', (
    tester,
  ) async {
    final pending = Completer<void>();
    final repo = _TestCafeRepository()
      ..failFirstRead = false
      ..failFirstAdd = false
      ..pendingAdd = pending;
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [accessProvider.overrideWith((ref)=>Stream.value(const AccountAccess(admin:true))),cafeRepositoryProvider.overrideWith((ref) async => repo)],
        child: const CampusBitesApp(),
      ),
    );
    final router = GoRouter.of(tester.element(find.text('Search cafés')));
    router.goNamed(AppRoute.home.name);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add café'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'North Gate Café');
    await tester.enterText(fields.last, 'North gate');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('North Gate Café'), findsOneWidget);
    expect(find.text('Waiting to sync with Firebase'), findsOneWidget);
    expect(find.text('Saved'), findsNothing);

    pending.completeError(
      const CafeDataException('Permission denied on reconnect.'),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Permission denied on reconnect.'),
      findsOneWidget,
    );
  });
}
