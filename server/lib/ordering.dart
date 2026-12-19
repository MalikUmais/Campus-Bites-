import 'package:uuid/uuid.dart';

import 'auth.dart';
import 'firestore.dart';

const badInput = ApiError(
  400,
  'invalid',
  'Check the information and try again.',
);
const noOrder = ApiError(
  404,
  'order_unavailable',
  'This order is unavailable.',
);
const unavailable = ApiError(
  409,
  'item_unavailable',
  'An item or portion is no longer available. Review your cart.',
);
const priceChanged = ApiError(
  409,
  'price_changed',
  'Prices changed. Review the updated cart before placing the order.',
);
const invalidPickup = ApiError(
  409,
  'pickup_invalid',
  'This pickup code is incorrect or has expired. Ask staff for a fresh code.',
);
const cafeUnavailable = ApiError(
  404,
  'cafe_unavailable',
  'This café is no longer published.',
);

String documentId(Object? value) {
  if (value is! String || !RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(value)) {
    throw badInput;
  }
  return value;
}

class Ordering {
  Ordering(this.db, {DateTime Function()? clock}) : now = clock ?? DateTime.now;
  final Firestore db;
  final DateTime Function() now;

  Future<Json> menu(String cafeId) async {
    final hut = await db.get('huts/$cafeId');
    if (hut?.data['published'] != true) throw cafeUnavailable;
    final docs = await db.query('menu', parent: 'huts/$cafeId');
    final version = ([
      hut!.updateTime,
      ...docs.map((doc) => doc.updateTime),
    ]..sort()).last;
    final items = docs.where((doc) => doc.data['published'] == true).toList()
      ..sort((a, b) => '${a.data['name']}'.compareTo('${b.data['name']}'));
    return {
      'cafeId': cafeId,
      'version': '$version-${docs.length}',
      'items': [
        for (final item in items) {...item.data, 'id': item.id},
      ],
    };
  }

  Future<void> active(Transaction tx, String uid) async {
    if (await tx.get('deletions/$uid') != null) throw denied;
  }

  Future<void> staff(Transaction tx, String uid, String cafeId) async {
    await active(tx, uid);
    if ((await tx.get('system/access'))?.data['superAdminUid'] == uid) return;
    final role = (await tx.get('roles/$uid'))?.data;
    if (role?['role'] != 'operator' || role?['hutId'] != cafeId) throw denied;
  }

  Future<Json> checkout(String uid, Json body) async {
    final cafeId = documentId(body['cafeId']);
    final requestId = documentId(body['requestId']);
    if (!Uuid.isValidUUID(fromString: requestId)) throw badInput;
    final orderId = requestId;
    final path = 'orders/$orderId';
    return db.transaction((tx) async {
      await active(tx, uid);
      final prior = await tx.get(path);
      if (prior != null) {
        if (prior.data['ownerUid'] != uid || prior.data['cafeId'] != cafeId) {
          throw denied;
        }
        return {'orderId': orderId};
      }
      final role = await tx.get('roles/$uid');
      if (role?.data['role'] == 'operator' ||
          (await tx.get('system/access'))?.data['superAdminUid'] == uid) {
        throw denied;
      }
      final hut = (await tx.get('huts/$cafeId'))?.data;
      if (hut == null || hut['published'] != true) throw cafeUnavailable;
      if (hut['open'] != true) {
        throw const ApiError(
          409,
          'cafe_closed',
          'This café is closed for new orders.',
        );
      }
      final wait = body['pickupDelay'];
      if (wait is! int || !const [0, 15, 30].contains(wait)) throw badInput;
      final submitted = body['lines'];
      if (submitted is! List || submitted.isEmpty || submitted.length > 30) {
        throw badInput;
      }
      final lines = <Json>[];
      var total = 0;
      for (final raw in submitted) {
        if (raw is! Json) throw badInput;
        final itemId = documentId(raw['itemId']);
        final quantity = raw['quantity'];
        final portion = raw['portion'];
        final notes = raw['notes'];
        if (quantity is! int ||
            quantity < 1 ||
            quantity > 20 ||
            portion is! String ||
            portion.length > 48 ||
            notes is! String ||
            notes.length > 200) {
          throw badInput;
        }
        final item = (await tx.get('huts/$cafeId/menu/$itemId'))?.data;
        if (item?['published'] != true || item?['available'] != true) {
          throw unavailable;
        }
        final matches = (item!['portions'] as List).where(
          (p) => p['name'] == portion,
        );
        final price = matches.singleOrNull?['priceMinor'];
        if (price is! int || price <= 0 || price > 10000000) throw unavailable;
        if (price != raw['priceMinor']) throw priceChanged;
        total += price * quantity;
        lines.add({
          'itemId': itemId,
          'name': item['name'],
          'portion': portion,
          'priceMinor': price,
          'quantity': quantity,
          'notes': notes.trim(),
        });
      }
      final timestamp = now().toUtc();
      tx.put(path, {
        'ownerUid': uid,
        'cafeId': cafeId,
        'cafeName': hut['name'],
        'location': hut['location'],
        'status': 'placed',
        'lines': lines,
        'totalMinor': total,
        'payment': 'pay_at_pickup',
        'createdAt': timestamp,
        'pickupAt': timestamp.add(
          Duration(minutes: (hut['minutes'] as int) + wait),
        ),
        'placedAt': timestamp,
      });
      return {'orderId': orderId};
    });
  }

  Future<void> advance(String uid, String orderId, Object? requested) async {
    if (requested != 'preparing' && requested != 'ready') throw badInput;
    await db.transaction((tx) async {
      final order = await tx.get('orders/$orderId');
      if (order == null) throw noOrder;
      await staff(tx, uid, order.data['cafeId'] as String);
      if (order.data['status'] == requested) return;
      final expected = requested == 'ready' ? 'preparing' : 'placed';
      if (order.data['status'] != expected) {
        throw const ApiError(
          409,
          'order_status',
          'The order status changed. Refresh and try again.',
        );
      }
      tx.put(order.path, {
        'status': requested,
        '${requested}At': now(),
      }, merge: true);
      if (requested == 'ready') {
        tx.put('readyAlerts/$orderId', {
          'uid': order.data['ownerUid'],
          'sent': false,
        });
      }
    });
  }

  Future<Json> pickupCode(String uid, String orderId) => db.transaction((
    tx,
  ) async {
    final order = await tx.get('orders/$orderId');
    if (order == null) throw noOrder;
    await staff(tx, uid, order.data['cafeId'] as String);
    if (order.data['status'] != 'ready') throw invalidPickup;
    final path = 'pickupCodes/$orderId';
    final previous = (await tx.get(path))?.data;
    final expiry = previous?['expiresAt'] as DateTime?;
    if (expiry != null && expiry.isAfter(now())) {
      return {'code': previous!['code'], 'expiresAt': expiry.toIso8601String()};
    }
    final expires = now().toUtc().add(const Duration(minutes: 5));
    final code = const Uuid().v4().replaceAll('-', '').substring(0, 16);
    tx.put(path, {'code': code, 'expiresAt': expires});
    return {'code': code, 'expiresAt': expires.toIso8601String()};
  });

  Future<void> collect(String uid, String orderId, Object? code) =>
      db.transaction((tx) async {
        final order = await tx.get('orders/$orderId');
        if (order == null) throw noOrder;
        await active(tx, uid);
        if (order.data['ownerUid'] != uid) throw denied;
        final pickup = await tx.get('pickupCodes/$orderId');
        if (!canCollect(
          status: order.data['status'],
          issuedCode: pickup?.data['code'],
          suppliedCode: code,
          expiry: pickup?.data['expiresAt'] as DateTime?,
          now: now(),
        )) {
          throw invalidPickup;
        }
        tx.put(order.path, {
          'status': 'collected',
          'collectedAt': now(),
        }, merge: true);
        // Keep the actor audit separate from the order shown to staff.
        tx.put('pickupAudit/$orderId', {
          'confirmedBy': uid,
          'confirmedAt': now(),
        });
        tx.delete(pickup!.path);
      });

  static bool canCollect({
    required Object? status,
    required Object? issuedCode,
    required Object? suppliedCode,
    required DateTime? expiry,
    required DateTime now,
  }) =>
      status == 'ready' &&
      issuedCode is String &&
      issuedCode == suppliedCode &&
      expiry != null &&
      expiry.isAfter(now);
}
