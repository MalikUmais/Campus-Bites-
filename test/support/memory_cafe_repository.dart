import 'dart:async';

import 'package:campus_bites/data/cafe.dart';
import 'package:campus_bites/data/cafe_repository.dart';
const sampleCafes = [
  Cafe('MH', 'Majeed Huts', 'Near the basketball ground', true, 15),
  Cafe('BH', 'Bio Huts', 'Near the IT department', true, 12),
  Cafe('LC', 'Library Café', 'Next to the main library', false, 0),
];

class MemoryCafeRepository implements CafeRepository {
  MemoryCafeRepository({List<Cafe> seed = sampleCafes})
    : _cafes = List.unmodifiable(seed),
      _positions = {for (var i = 0; i < seed.length; i++) seed[i].id: i};

  final _changes = StreamController<List<Cafe>>.broadcast();
  final Map<String, int> _positions;
  List<Cafe> _cafes;
  int _nextId = 1;

  @override
  Stream<List<Cafe>> watchAll() => Stream.multi((listener) {
    final updates = _changes.stream.listen(
      listener.add,
      onDone: listener.close,
    );
    listener.add(_cafes);
    listener.onCancel = updates.cancel;
  });

  void _save(List<Cafe> cafes) {
    _cafes = List.unmodifiable(cafes);
    _changes.add(_cafes);
  }

  Future<void> dispose() => _changes.close();

  @override
  Future<CafeWrite> add({
    required String name,
    required String location,
    required bool open,
    bool published = true,
    int minutes = 0,
  }) async {
    final id = 'cafe-${_nextId++}';
    _positions[id] = 1 - _nextId;
    _save([Cafe(id, name.trim(), location.trim(), open, minutes, published: published), ..._cafes]);
    return const CafeWrite.saved();
  }

  Future<CafeWrite> _update(String id, Cafe Function(Cafe) change) async {
    if (!_cafes.any((cafe) => cafe.id == id)) {
      throw const CafeDataException('This café no longer exists.');
    }
    _save([
      for (final cafe in _cafes)
        if (cafe.id == id) change(cafe) else cafe,
    ]);
    return const CafeWrite.saved();
  }

  @override
  Future<CafeWrite> update(
    String id, {
    required String name,
    required String location,
    required bool open,
    bool published = true,
    int? minutes,
  }) => _update(
    id,
    (cafe) =>
        Cafe(cafe.id, name.trim(), location.trim(), open, minutes ?? cafe.minutes,
          favorite: cafe.favorite, published: published, createdAt: cafe.createdAt),
  );

  @override
  Future<CafeWrite> setFavorite(String id, bool favorite) =>
      _update(id, (cafe) => cafe.copyWith(favorite: favorite));

  @override
  Future<CafeWrite> remove(String id) async {
    _save(_cafes.where((cafe) => cafe.id != id).toList());
    return const CafeWrite.saved();
  }

  @override
  Future<CafeWrite> restore(Cafe cafe) async {
    if (!_cafes.any((item) => item.id == cafe.id)) {
      final position = _positions.putIfAbsent(cafe.id, () => _positions.length);
      final index = _cafes.indexWhere(
        (item) => _positions[item.id]! > position,
      );
      _save([..._cafes]..insert(index < 0 ? _cafes.length : index, cafe));
    }
    return const CafeWrite.saved();
  }
}
