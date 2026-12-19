import 'cafe.dart';

abstract interface class CafeRepository {
  Stream<List<Cafe>> watchAll();
  Future<CafeWrite> add({
    required String name,
    required String location,
    required bool open,
    bool published = true,
    int minutes = 0,
  });
  Future<CafeWrite> update(
    String id, {
    required String name,
    required String location,
    required bool open,
    bool published = true,
    int? minutes,
  });
  Future<CafeWrite> setFavorite(String id, bool favorite);
  Future<CafeWrite> remove(String id);
  Future<CafeWrite> restore(Cafe cafe);
}

/// A write can appear in Firestore's local cache before the server confirms it.
class CafeWrite {
  const CafeWrite.saved() : pending = null;
  const CafeWrite.pending(Future<void> confirmation) : pending = confirmation;

  final Future<void>? pending;
}

class CafeDataException implements Exception {
  const CafeDataException(this.message);

  final String message;
}
