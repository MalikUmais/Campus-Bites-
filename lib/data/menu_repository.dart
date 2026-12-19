import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/menu_item.dart';
import 'campus_api.dart';
import 'local_store.dart';

typedef MenuResult = ({MenuSnapshot snapshot, DateTime? cachedAt});

final menuProvider = FutureProvider.autoDispose.family<MenuResult, String>(
  (ref, cafeId) => MenuRepository(
    ref.watch(campusApiProvider),
    ref.watch(localStoreProvider),
  ).load(cafeId),
  retry: (_, _) => null,
);

final adminMenuProvider = StreamProvider.autoDispose
    .family<List<MenuItem>, String>(
      (ref, cafeId) => menuCollection(cafeId)
          .orderBy('name')
          .snapshots()
          .map(
            (snapshot) => [
              for (final doc in snapshot.docs)
                MenuItem.fromJson({...doc.data(), 'id': doc.id}),
            ],
          ),
      retry: (_, _) => null,
    );

CollectionReference<Map<String, dynamic>> menuCollection(String cafeId) =>
    FirebaseFirestore.instance
        .collection('huts')
        .doc(cafeId)
        .collection('menu');

class MenuRepository {
  MenuRepository(this.api, this.store);
  final CampusApi api;
  final LocalStore store;

  Future<MenuResult> load(String cafeId) async {
    final key = 'menu:$cafeId';
    Map<String, dynamic> response;
    MenuSnapshot snapshot;
    try {
      response = await api.request(
        '/v1/cafes/${Uri.encodeComponent(cafeId)}/menu',
        authenticated: false,
      );
      snapshot = decode(response, cafeId);
    } catch (error) {
      // A confirmed unpublish must replace previously cached public data.
      if (error is ApiException && error.code == 'cafe_unavailable') {
        await store.remove(key);
        rethrow;
      }
      final cached = await store.read(key);
      if (cached == null) rethrow;
      return (
        snapshot: decode(
          jsonDecode(cached.body) as Map<String, dynamic>,
          cafeId,
        ),
        cachedAt: cached.savedAt,
      );
    }
    try {
      await store.write(key, response);
    } catch (_) {
      // A browser may disallow storage. A valid live menu still works.
    }
    return (snapshot: snapshot, cachedAt: null);
  }

  static MenuSnapshot decode(Map<String, dynamic> json, String cafeId) {
    for (final item in json['items'] as List) {
      final portions = (item as Map)['portions'] as List;
      if (portions.any((portion) => (portion as Map)['priceMinor'] is! int)) {
        throw const FormatException('Menu prices must be integer minor units.');
      }
    }
    final snapshot = MenuSnapshot.fromJson(json);
    final ids = <String>{};
    if (snapshot.cafeId != cafeId || snapshot.version.isEmpty) {
      throw const FormatException('Menu identity does not match the café.');
    }
    for (final item in snapshot.items) {
      final names = <String>{};
      if (!ids.add(item.id) ||
          item.id.isEmpty ||
          item.name.trim().isEmpty ||
          item.category.trim().isEmpty ||
          !item.published ||
          item.portions.isEmpty ||
          item.portions.any(
            (p) =>
                p.name.trim().isEmpty || p.priceMinor < 1 || !names.add(p.name),
          )) {
        throw const FormatException('The menu contains invalid items.');
      }
    }
    return snapshot;
  }
}
