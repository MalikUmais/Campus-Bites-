import 'dart:io';

import 'package:http/http.dart' as http;

import 'auth.dart';
import 'firestore.dart';

class AccountDeletion {
  AccountDeletion(this.db, this.auth, this.adminClient);
  final Firestore db;
  final FirebaseIdentity auth;
  final http.Client adminClient;

  Future<void> request(Identity user) async {
    final now = DateTime.now();
    if (now.difference(user.authTime) > const Duration(minutes: 5)) {
      throw const ApiError(
        401,
        'recent_sign_in',
        'Confirm your password to delete your account.',
      );
    }
    await db.transaction((tx) async {
      if ((await tx.get('system/access'))?.data['superAdminUid'] == user.uid) {
        throw const ApiError(
          409,
          'admin_account',
          'Transfer super admin access before deleting this account.',
        );
      }
      final path = 'deletions/${user.uid}';
      if (await tx.get(path) == null) {
        tx.put(path, {'requestedAt': now, 'completed': false});
      }
    });
    await finish(user.uid);
  }

  Future<void> drain() async {
    for (final account in await db.query(
      'deletions',
      field: 'completed',
      equals: false,
      limit: 50,
    )) {
      try {
        await finish(account.id);
      } catch (error) {
        stderr.writeln(
          'Account deletion will be retried: ${error.runtimeType}',
        );
      }
    }
    final expired = await db.query(
      'deletions',
      field: 'purgeAt',
      operation: 'LESS_THAN_OR_EQUAL',
      equals: DateTime.now(),
      limit: 100,
    );
    if (expired.isNotEmpty) {
      await db.commit([for (final account in expired) db.delete(account.path)]);
    }
  }

  Future<void> finish(String uid) async {
    for (final group in ['favorites', 'settings', 'cafes']) {
      await _deleteQuery(group, parent: 'users/$uid');
    }
    await _deleteQuery('pushDevices', field: 'uid', equals: uid);
    while (true) {
      final orders = await db.query(
        'orders',
        field: 'ownerUid',
        equals: uid,
        limit: 30,
      );
      if (orders.isEmpty) break;
      for (final order in orders) {
        final alertPath = 'readyAlerts/${order.id}';
        // Remove the source event first so an in-flight delivery can't recreate a receipt.
        await db.commit([db.delete(alertPath)]);
        await _deleteQuery('deliveries', parent: alertPath);
        await db.commit([
          db.delete('pickupCodes/${order.id}'),
          db.delete('pickupAudit/${order.id}'),
          db.delete(order.path),
        ]);
      }
    }
    // Remove audit records for this account and the staff assignment.
    await _deleteQuery('pickupAudit', field: 'confirmedBy', equals: uid);
    await db.commit([db.delete('roles/$uid'), db.delete('users/$uid')]);
    await auth.deleteUser(uid, adminClient);
    // Existing Firebase ID tokens can still reach Firestore until they expire.
    await db.commit([
      db.put('deletions/$uid', {
        'completed': true,
        'purgeAt': DateTime.now().add(const Duration(hours: 2)),
      }, merge: true),
    ]);
  }

  Future<void> _deleteQuery(
    String collection, {
    String parent = '',
    String? field,
    String? equals,
  }) async {
    while (true) {
      final docs = await db.query(
        collection,
        parent: parent,
        field: field,
        equals: equals,
        limit: 100,
      );
      if (docs.isEmpty) return;
      await db.commit([for (final doc in docs) db.delete(doc.path)]);
    }
  }
}
