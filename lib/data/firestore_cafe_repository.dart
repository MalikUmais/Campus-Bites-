import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/account_access.dart';
import 'cafe.dart';
import 'cafe_repository.dart';

class FirestoreCafeRepository implements CafeRepository {
  FirestoreCafeRepository(FirebaseFirestore db,String uid,this.access)
    : _cafes=db.collection('huts'), _favorites=db.collection('users').doc(uid).collection('favorites');
  final AccountAccess access;
  final CollectionReference<Map<String,dynamic>> _cafes, _favorites;

  @override
  Stream<List<Cafe>> watchAll() => Stream.multi((out){
    List<Cafe>? huts;
    Set<String>? favorites;
    void emit(){
      if(huts==null || favorites==null) return;
      out.add([for(final hut in huts!) hut.copyWith(favorite:favorites!.contains(hut.id))]);
    }
    final query = access.admin ? _cafes : _cafes.where('published',isEqualTo:true);
    final a=query.snapshots().listen((snap){
      try {
        huts=snap.docs.map(_fromDocument).toList()..sort((a,b)=>(b.createdAt?.millisecondsSinceEpoch ?? 0).compareTo(a.createdAt?.millisecondsSinceEpoch ?? 0));
        emit();
      } catch(e){out.addError(_messageFor(e));}
    },onError:(Object e)=>out.addError(_messageFor(e)));
    final b=_favorites.snapshots().listen((snap){favorites=snap.docs.map((d)=>d.id).toSet();emit();},onError:(Object e)=>out.addError(_messageFor(e)));
    out.onCancel=()async{await a.cancel();await b.cancel();};
  });

  @override
  Future<CafeWrite> add({
    required String name,
    required String location,
    required bool open,
    bool published = true,
  }) {
    final cafe = Cafe(_cafes.doc().id, name.trim(), location.trim(), open, 0, published: published);
    return _write(() => _cafes.doc(cafe.id).set(_documentFor(cafe)));
  }

  @override
  Future<CafeWrite> update(
    String id, {
    required String name,
    required String location,
    required bool open,
    bool published = true,
  }) => _write(
    () => _cafes.doc(id).update({
      if(access.admin) 'name': name.trim(),
      if(access.admin) 'location': location.trim(),
      if(access.admin) 'published': published,
      'open': open,
    }),
  );

  @override
  Future<CafeWrite> setFavorite(String id, bool favorite) =>
      _write(() => favorite ? _favorites.doc(id).set({'saved':true}) : _favorites.doc(id).delete());

  @override
  Future<CafeWrite> remove(String id) => _write(() => _cafes.doc(id).delete());

  @override
  Future<CafeWrite> restore(Cafe cafe) =>
      _write(() => _cafes.doc(cafe.id).set(_documentFor(cafe)));

  static Cafe _fromDocument(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final name = data['name'];
    final location = data['location'];
    final open = data['open'];
    final minutes = data['minutes'];
    final published = data['published'];
    final createdAt = data['createdAt'];
    if (name is! String ||
        name.trim().isEmpty ||
        location is! String ||
        open is! bool ||
        minutes is! int ||
        published is! bool ||
        (createdAt != null && createdAt is! Timestamp)) {
      throw const CafeDataException(
        'A café document has invalid fields. Check the schema in the project guide.',
      );
    }
    return Cafe(
      doc.id,
      name,
      location,
      open,
      minutes,
      published: published,
      createdAt: (createdAt as Timestamp?)?.toDate(),
    );
  }

  static Map<String, dynamic> _documentFor(Cafe cafe) => {
    'name': cafe.name,
    'location': cafe.location,
    'open': cafe.open,
    'minutes': cafe.minutes,
    'published': cafe.published,
    'createdAt': cafe.createdAt == null
        ? FieldValue.serverTimestamp()
        : Timestamp.fromDate(cafe.createdAt!),
  };

  Future<CafeWrite> _write(Future<void> Function() operation) async {
    final confirmation = _confirm(operation);
    try {
      await confirmation.timeout(const Duration(seconds: 3));
      return const CafeWrite.saved();
    } on TimeoutException {
      // The SDK keeps the local write queued and completes this future after reconnecting.
      return CafeWrite.pending(confirmation);
    }
  }

  Future<void> _confirm(Future<void> Function() operation) async {
    try {
      await operation();
    } catch (error, stack) {
      Error.throwWithStackTrace(_messageFor(error), stack);
    }
  }

  static CafeDataException _messageFor(Object error) {
    if (error is CafeDataException) return error;
    if (error is UnsupportedError) {
      return const CafeDataException(
        'Firebase is not configured for this platform. Follow the Firebase setup in PROJECT_GUIDE.md.',
      );
    }
    if (error is TimeoutException) {
      return const CafeDataException(
        'Firebase took too long to connect. Check your network and retry.',
      );
    }
    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' => const CafeDataException(
          'Firebase denied access. Check that the café rules are published in your project.',
        ),
        'operation-not-allowed' ||
        'admin-restricted-operation' => const CafeDataException(
          'Check the sign-in provider in Firebase Authentication and retry.',
        ),
        'network-request-failed' || 'unavailable' => const CafeDataException(
          'Firebase is unreachable. Check your connection and retry.',
        ),
        'not-found' => const CafeDataException(
          'This café no longer exists or Firestore has not been created.',
        ),
        _ => const CafeDataException(
          'Firebase could not complete the request. Check the setup and try again.',
        ),
      };
    }
    return const CafeDataException(
      'The café data could not be accessed. Try again.',
    );
  }
}
