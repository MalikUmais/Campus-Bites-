import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/account_access.dart';

final accessProvider = StreamProvider<AccountAccess>((ref) async* {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final db = FirebaseFirestore.instance;
  try {
    final access = await db.collection('system').doc('access').get().timeout(const Duration(seconds: 4));
    if (access.data()?['superAdminUid'] == uid) {
      yield const AccountAccess(admin: true);
      return;
    }
  } on FirebaseException catch (error) {
    if (error.code != 'permission-denied' && error.code != 'unavailable') rethrow;
  } on TimeoutException {
    // Keep the public catalogue usable while Firestore is unreachable.
  }
  yield const AccountAccess();
  yield* db.collection('roles').doc(uid).snapshots().map((doc) {
    final data = doc.data();
    return AccountAccess(hutId: data?['role'] == 'operator' ? data!['hutId'] as String? : null);
  });
});

class Accounts {
  static FirebaseAuth get auth => FirebaseAuth.instance;

  static Future<void> authSignOut()=>auth.signOut();

  static Future<void> register(String name, String email, String password) async {
    final guest = auth.currentUser;
    final result = guest != null && guest.isAnonymous
        ? await guest.linkWithCredential(EmailAuthProvider.credential(email: email, password: password))
        : await auth.createUserWithEmailAndPassword(email: email, password: password);
    await result.user!.updateDisplayName(name.trim());
    await result.user!.sendEmailVerification();
  }

  static Future<void> refreshVerification() async {
    await auth.currentUser!.reload();
    await auth.currentUser?.getIdToken(true);
  }

  static Future<void> removeOperator(String uid,String hutId) async {
    final db=FirebaseFirestore.instance;
    final role=db.collection('roles').doc(uid);
    await db.runTransaction((tx) async {
      final data=(await tx.get(role)).data();
      if(data?['role']!='operator' || data?['hutId']!=hutId) throw StateError('Assignment does not match');
      tx.delete(role);
    });
  }

  static Future<void> assignOperator(String uid, String hutId) =>
    FirebaseFirestore.instance.collection('roles').doc(uid).set({'role':'operator','hutId':hutId});
}
