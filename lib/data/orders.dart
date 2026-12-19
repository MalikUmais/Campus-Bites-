import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'cart_repository.dart';

enum OrderStatus {
  placed('Placed'),
  preparing('Preparing'),
  ready('Ready'),
  collected('Collected');

  const OrderStatus(this.label);
  final String label;

  OrderStatus? get staffNext => switch (this) {
    placed => preparing,
    preparing => ready,
    _ => null,
  };
}

class CampusOrder {
  CampusOrder(DocumentSnapshot<Map<String, dynamic>> doc)
    : this.fromData(doc.id, doc.data()!);

  CampusOrder.fromData(this.id, Map<String, dynamic> data)
    : cafeName = data['cafeName'] as String,
      cafeId = data['cafeId'] as String,
      location = data['location'] as String,
      pickupAt = (data['pickupAt'] as Timestamp).toDate(),
      total = data['totalMinor'] as int,
      status = OrderStatus.values.byName(data['status'] as String),
      lines = [
        for (final line in data['lines'] as List)
          CartLine.fromJson(Map<String, dynamic>.from(line as Map)),
      ],
      timeline = {
        for (final step in OrderStatus.values)
          if (data['${step.name}At'] case final Timestamp timestamp)
            step: timestamp.toDate(),
      };

  final String id, cafeName, cafeId, location;
  final DateTime pickupAt;
  final int total;
  final OrderStatus status;
  final List<CartLine> lines;
  final Map<OrderStatus, DateTime> timeline;
}

final orderProvider = StreamProvider.autoDispose.family<CampusOrder?, String>(
  (ref, id) => FirebaseFirestore.instance
      .collection('orders')
      .doc(id)
      .snapshots(includeMetadataChanges: true)
      .where((doc) => !doc.metadata.isFromCache)
      .map((doc) => doc.exists ? CampusOrder(doc) : null),
  retry: (_, _) => null,
);

typedef OrdersScope = ({String field, String id});

final orderListProvider = StreamProvider.autoDispose
    .family<List<CampusOrder>, OrdersScope>(
      (ref, scope) => FirebaseFirestore.instance
          .collection('orders')
          .where(scope.field, isEqualTo: scope.id)
          .orderBy('createdAt', descending: true)
          .snapshots(includeMetadataChanges: true)
          .where((snap) => !snap.metadata.isFromCache)
          .map((snap) => snap.docs.map(CampusOrder.new).toList()),
      retry: (_, _) => null,
    );
