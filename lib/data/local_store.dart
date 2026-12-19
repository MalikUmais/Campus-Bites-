import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'local_store.g.dart';

class LocalRecords extends Table {
  TextColumn get key => text()();
  TextColumn get body => text()();
  DateTimeColumn get savedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [LocalRecords])
class LocalStore extends _$LocalStore {
  LocalStore([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'campus_bites',
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.dart.js'),
              ),
            ),
      );

  @override
  int get schemaVersion => 1;

  Future<LocalRecord?> read(String key) => (select(
    localRecords,
  )..where((row) => row.key.equals(key))).getSingleOrNull();

  Stream<LocalRecord?> watch(String key) => (select(
    localRecords,
  )..where((row) => row.key.equals(key))).watchSingleOrNull();

  Future<void> write(String key, Object body) async {
    await into(localRecords).insertOnConflictUpdate(
      LocalRecordsCompanion.insert(
        key: key,
        body: jsonEncode(body),
        savedAt: DateTime.now(),
      ),
    );
  }

  Future<void> remove(String key) async {
    await (delete(localRecords)..where((row) => row.key.equals(key))).go();
  }
}

final localStoreProvider = Provider<LocalStore>((ref) {
  final store = LocalStore();
  ref.onDispose(store.close);
  return store;
});
