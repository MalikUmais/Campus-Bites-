import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'accounts.dart';
import 'cafe.dart';
import 'cafe_repository.dart';
import 'firestore_cafe_repository.dart';
import 'campus_api.dart';
import 'local_store.dart';

final cafeRepositoryProvider = FutureProvider<CafeRepository>(
  (ref) async {
    final store = apiBaseUrl.isEmpty ? null : ref.watch(localStoreProvider);
    final access = await ref.watch(accessProvider.future);
    return FirestoreCafeRepository(FirebaseFirestore.instance,
      FirebaseAuth.instance.currentUser!.uid, access, store: store);
  },
  retry: (_, _) => null,
);

final cafeCatalogProvider = StreamProvider<List<Cafe>>((ref) async* {
  final repo = await ref.watch(cafeRepositoryProvider.future);
  yield* repo.watchAll();
}, retry: (_, _) => null);

final cafeProvider = Provider.autoDispose.family<AsyncValue<Cafe?>, String>((
  ref,
  id,
) {
  return ref
      .watch(cafeCatalogProvider)
      .whenData((cafes) => cafes.where((cafe) => cafe.id == id).firstOrNull);
});
