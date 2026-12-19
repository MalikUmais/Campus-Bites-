import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/account_access.dart';

final _superAdminUidProvider = StreamProvider<String?>((ref) => FirebaseFirestore
    .instance.collection('system').doc('access').snapshots()
    .map((doc) => doc.data()?['superAdminUid'] as String?));

final accessProvider = StreamProvider<AccountAccess>((ref) async* {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  if (uid == await ref.watch(_superAdminUidProvider.future)) {
    yield const AccountAccess(admin: true);
    return;
  }
  yield* FirebaseFirestore.instance.collection('roles').doc(uid).snapshots().map((doc) {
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
