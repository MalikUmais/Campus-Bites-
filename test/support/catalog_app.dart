import 'package:campus_bites/data/cafe_catalog.dart';
import 'package:campus_bites/main.dart';
import 'package:campus_bites/data/accounts.dart';
import 'package:campus_bites/domain/account_access.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'memory_cafe_repository.dart';

Future<void> pumpCatalogApp(WidgetTester tester, {
  AccountAccess access = const AccountAccess(admin: true),
}) async {
  final repo = MemoryCafeRepository();
  addTearDown(repo.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [accessProvider.overrideWith((ref)=>Stream.value(access)),cafeRepositoryProvider.overrideWith((ref) async => repo)],
      child: const CampusBitesApp(),
    ),
  );
  await tester.pumpAndSettle();
}
