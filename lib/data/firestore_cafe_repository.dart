import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import 'cafe.dart';
import 'cafe_repository.dart';

class FirestoreCafeRepository implements CafeRepository {
  FirestoreCafeRepository(FirebaseFirestore firestore, String userId)
    : _cafes = firestore.collection('users').doc(userId).collection('cafes');

  final CollectionReference<Map<String, dynamic>> _cafes;

  static Future<FirestoreCafeRepository> connect() async {
    try {
      final app = Firebase.apps.isEmpty
          ? await Firebase.initializeApp(
              options: DefaultFirebaseOptions.currentPlatform,
            )
          : Firebase.app();
      final auth = FirebaseAuth.instanceFor(app: app);
      // The first auth event includes any session restored from device storage.
      final restored = await auth.authStateChanges().first.timeout(
        const Duration(seconds: 15),
      );
      final user =
          restored ??
          (await auth.signInAnonymously().timeout(const Duration(seconds: 15)))
              .user;
      if (user == null) {
        throw const CafeDataException(
          'Firebase did not return a signed-in user. Try again.',
        );
      }
      return FirestoreCafeRepository(
        FirebaseFirestore.instanceFor(app: app),
        user.uid,
      );
    } catch (error) {
      throw _messageFor(error);
    }
  }

  @override
  Stream<List<Cafe>> watchAll() => _cafes
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) => List<Cafe>.unmodifiable(snapshot.docs.map(_fromDocument)),
      )
      .handleError((Object error, StackTrace stack) {
        Error.throwWithStackTrace(_messageFor(error), stack);
      });

  @override
  Future<CafeWrite> add({
    required String name,
    required String location,
    required bool open,
  }) {
    final cafe = Cafe(_cafes.doc().id, name.trim(), location.trim(), open, 0);
    return _write(() => _cafes.doc(cafe.id).set(_documentFor(cafe)));
  }

  @override
  Future<CafeWrite> update(
    String id, {
    required String name,
    required String location,
    required bool open,
  }) => _write(
    () => _cafes.doc(id).update({
      'name': name.trim(),
      'location': location.trim(),
      'open': open,
    }),
  );

  @override
  Future<CafeWrite> setFavorite(String id, bool favorite) =>
      _write(() => _cafes.doc(id).update({'favorite': favorite}));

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
    final favorite = data['favorite'];
    final createdAt = data['createdAt'];
    if (name is! String ||
        name.trim().isEmpty ||
        location is! String ||
        open is! bool ||
        minutes is! int ||
        favorite is! bool ||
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
      favorite: favorite,
      createdAt: (createdAt as Timestamp?)?.toDate(),
    );
  }

  static Map<String, dynamic> _documentFor(Cafe cafe) => {
    'name': cafe.name,
    'location': cafe.location,
    'open': cafe.open,
    'minutes': cafe.minutes,
    'favorite': cafe.favorite,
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
          'Enable Anonymous sign-in in Firebase Authentication and retry.',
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
