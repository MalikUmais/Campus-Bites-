import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'auth.dart';
import 'firestore.dart';
import 'ordering.dart';

class ReadyAlerts {
  ReadyAlerts(
    this.db,
    this.ordering,
    this.client,
    this.project, {
    required this.enabled,
  });
  final Firestore db;
  final Ordering ordering;
  final http.Client client;
  final String project;
  final bool enabled;

  Future<void> register(String uid, Json body) async {
    final installation = documentId(body['installation']);
    final fid = body['fid'];
    if (fid != null &&
        (fid is! String || !RegExp(r'^[A-Za-z0-9_-]{22}$').hasMatch(fid))) {
      throw badInput;
    }
    final path = 'pushDevices/$installation';
    await db.transaction((tx) async {
      await ordering.active(tx, uid);
      if (fid == null) {
        if ((await tx.get(path))?.data['uid'] == uid) tx.delete(path);
      } else {
        final preferences = await tx.get('users/$uid/settings/preferences');
        if (preferences?.data['notifications'] != true) throw denied;
        tx.put(path, {'uid': uid, 'fid': fid});
      }
    });
  }

  Future<void> drain() async {
    for (final event in await db.query(
      'readyAlerts',
      field: 'sent',
      equals: false,
      limit: 50,
    )) {
      try {
        await deliver(event.id);
      } catch (error) {
        stderr.writeln('Ready alert will be retried: ${error.runtimeType}');
      }
    }
  }

  Future<void> deliver(String orderId) async {
    if (!enabled) return;
    final eventPath = 'readyAlerts/$orderId';
    final event = await db.get(eventPath);
    if (event == null || event.data['sent'] == true) return;
    final uid = event.data['uid'] as String;
    final devices = await db.query('pushDevices', field: 'uid', equals: uid);
    var complete = true;
    for (final device in devices) {
      final receipt = '$eventPath/deliveries/${device.id}';
      final fid = await db.transaction((tx) async {
        final current = await tx.get(device.path);
        final preferences = await tx.get('users/$uid/settings/preferences');
        final order = await tx.get('orders/$orderId');
        final deletion = await tx.get('deletions/$uid');
        final delivery = await tx.get(receipt);
        if (current?.data['uid'] != uid ||
            preferences?.data['notifications'] != true ||
            order?.data['status'] != 'ready' ||
            deletion != null ||
            delivery?.data['done'] == true) {
          return '';
        }
        final lease = delivery?.data['lease'] as DateTime?;
        if (lease != null && lease.isAfter(DateTime.now())) return null;
        tx.put(receipt, {
          'lease': DateTime.now().add(const Duration(minutes: 2)),
          'done': false,
        });
        return current!.data['fid'] as String;
      });
      if (fid == '') continue;
      if (fid == null) {
        complete = false;
        continue;
      }
      final result = await client
          .post(
            Uri.https(
              'fcm.googleapis.com',
              '/v1/projects/$project/messages:send',
            ),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'message': {
                'fid': fid,
                'notification': {
                  'title': 'Your order is ready',
                  'body': 'Open Campus Bites for pickup details.',
                },
                'data': {'orderId': orderId, 'ownerUid': uid},
                'android': {
                  'notification': {'tag': orderId},
                },
                'apns': {
                  'headers': {'apns-collapse-id': orderId},
                },
              },
            }),
          )
          .timeout(const Duration(seconds: 20));
      final invalid =
          result.statusCode == 404 &&
          (jsonDecode(result.body)['error']?['details'] as List? ?? []).any(
            (detail) => detail['errorCode'] == 'UNREGISTERED',
          );
      if (result.statusCode == 200 || invalid) {
        await db.transaction((tx) async {
          final current = await tx.get(device.path);
          if (await tx.get(eventPath) == null) return;
          if (invalid &&
              current?.data['fid'] == fid &&
              current?.data['uid'] == uid) {
            tx.delete(device.path);
          }
          tx.put(receipt, {'done': true});
        });
      } else {
        complete = false;
        stderr.writeln(
          'FCM response ${result.statusCode}; delivery remains pending.',
        );
      }
    }
    if (complete) {
      await db.transaction((tx) async {
        if (await tx.get(eventPath) != null) {
          tx.put(eventPath, {'sent': true}, merge: true);
        }
      });
    }
  }
}
