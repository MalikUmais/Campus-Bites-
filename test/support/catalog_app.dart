import 'package:campus_bites/data/cafe_catalog.dart';
import 'package:campus_bites/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'memory_cafe_repository.dart';

Future<void> pumpCatalogApp(WidgetTester tester) async {
  final repo = MemoryCafeRepository();
  addTearDown(repo.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [cafeRepositoryProvider.overrideWith((ref) async => repo)],
      child: const CampusBitesApp(),
    ),
  );
}
