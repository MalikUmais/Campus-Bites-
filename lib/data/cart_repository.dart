import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'campus_api.dart';
import 'local_store.dart';
import 'menu_repository.dart';

class CartLine {
  const CartLine(
    this.itemId,
    this.name,
    this.portion,
    this.priceMinor,
    this.quantity,
    this.notes,
  );

  CartLine.fromJson(Map<String, dynamic> json)
    : this(
        json['itemId'] as String,
        json['name'] as String,
        json['portion'] as String,
        json['priceMinor'] as int,
        json['quantity'] as int,
        json['notes'] as String,
      );

  final String itemId, name, portion, notes;
  final int priceMinor, quantity;

  Map<String, Object> toJson() => {
    'itemId': itemId,
    'name': name,
    'portion': portion,
    'priceMinor': priceMinor,
    'quantity': quantity,
    'notes': notes,
  };

  CartLine withQuantity(int count) =>
      CartLine(itemId, name, portion, priceMinor, count, notes);
}

class Cart {
  const Cart(
    this.cafeId,
    this.cafeName,
    this.lines, {
    this.requestId,
    this.pickupDelay,
  });

  Cart.fromJson(Map<String, dynamic> json)
    : this(
        json['cafeId'] as String,
        json['cafeName'] as String,
        [
          for (final line in json['lines'] as List)
            CartLine.fromJson(line as Map<String, dynamic>),
        ],
        requestId: json['requestId'] as String?,
        pickupDelay: json['pickupDelay'] as int?,
      );

  final String cafeId, cafeName;
  final List<CartLine> lines;
  final String? requestId;
  final int? pickupDelay;

  int get total =>
      lines.fold(0, (total, line) => total + line.priceMinor * line.quantity);

  Map<String, Object?> toJson() => {
    'cafeId': cafeId,
    'cafeName': cafeName,
    'lines': lines.map((line) => line.toJson()).toList(),
    'requestId': requestId,
    'pickupDelay': pickupDelay,
  };
}

const pendingCheckout = ApiException(
  'pending',
  'Finish or retry checkout before changing your cart.',
);

final cartRepositoryProvider = Provider.family<CartRepository, String>((
  ref,
  uid,
) {
  return CartRepository(
    ref.watch(localStoreProvider),
    ref.watch(campusApiProvider),
    uid,
  );
});

final cartProvider = StreamProvider.autoDispose.family<Cart?, String>((
  ref,
  uid,
) {
  return ref.watch(cartRepositoryProvider(uid)).watch();
}, retry: (_, _) => null);

class CartRepository {
  CartRepository(this.store, this.api, String uid) : key = 'cart:$uid';
  final LocalStore store;
  final CampusApi api;
  final String key;

  Cart? _fromRow(LocalRecord? row) => row == null
      ? null
      : Cart.fromJson(jsonDecode(row.body) as Map<String, dynamic>);

  Future<Cart?> read() async => _fromRow(await store.read(key));
  Stream<Cart?> watch() => store.watch(key).map(_fromRow);

  Future<void> add(
    String cafeId,
    String cafeName,
    CartLine line, {
    String? replaceCafe,
  }) async {
    await store.transaction(() async {
      final existing = await read();
      if (existing?.requestId != null) throw pendingCheckout;
      if (existing != null &&
          existing.cafeId != cafeId &&
          existing.cafeId != replaceCafe) {
        throw const ApiException(
          'different_cafe',
          'Your cart already has items from another café.',
        );
      }
      final lines = <CartLine>[
        if (existing?.cafeId == cafeId) ...existing!.lines,
      ];
      final index = lines.indexWhere(
        (other) =>
            other.itemId == line.itemId &&
            other.portion == line.portion &&
            other.notes == line.notes,
      );
      if (index < 0) {
        if (lines.length == 30) {
          throw const ApiException(
            'cart_limit',
            'Your cart can hold up to 30 lines.',
          );
        }
        lines.add(line);
      } else {
        final count = lines[index].quantity + line.quantity;
        if (count > 20) {
          throw const ApiException(
            'cart_limit',
            'You can order up to 20 per cart line.',
          );
        }
        lines[index] = line.withQuantity(count);
      }
      await store.write(key, Cart(cafeId, cafeName, lines).toJson());
    });
  }

  Future<void> change(Cart displayed, CartLine line, int count) async {
    await store.transaction(() async {
      final current = await read();
      if (current == null || current.cafeId != displayed.cafeId) return;
      if (current.requestId != null) throw pendingCheckout;
      final lines = [...current.lines];
      final index = lines.indexWhere(
        (other) =>
            other.itemId == line.itemId &&
            other.portion == line.portion &&
            other.notes == line.notes,
      );
      if (index < 0) return;
      if (count == 0) {
        lines.removeAt(index);
      } else if (count >= 1 && count <= 20) {
        lines[index] = lines[index].withQuantity(count);
      }
      if (lines.isEmpty) {
        await store.remove(key);
      } else {
        await store.write(
          key,
          Cart(current.cafeId, current.cafeName, lines).toJson(),
        );
      }
    });
  }

  Future<int> refreshPrices(Cart displayed) async {
    final menu = await MenuRepository(api, store).load(displayed.cafeId);
    if (menu.cachedAt != null) {
      throw const ApiException(
        'offline',
        'Connect to the service to check prices.',
      );
    }
    return store.transaction(() async {
      final current = await read();
      if (current == null || current.cafeId != displayed.cafeId) return 0;
      if (current.requestId != null) throw pendingCheckout;
      final lines = <CartLine>[];
      for (final line in current.lines) {
        final item = menu.snapshot.items
            .where((item) => item.id == line.itemId && item.available)
            .firstOrNull;
        final portion = item?.portions
            .where((portion) => portion.name == line.portion)
            .firstOrNull;
        if (portion != null) {
          lines.add(
            CartLine(
              line.itemId,
              item!.name,
              line.portion,
              portion.priceMinor,
              line.quantity,
              line.notes,
            ),
          );
        }
      }
      if (lines.isEmpty) {
        await store.remove(key);
      } else {
        await store.write(
          key,
          Cart(current.cafeId, current.cafeName, lines).toJson(),
        );
      }
      return current.lines.length - lines.length;
    });
  }

  Future<String> place(Cart displayed, int delay) async {
    final submission = await store.transaction(() async {
      final current = await read();
      if (current == null ||
          jsonEncode(current.toJson()) != jsonEncode(displayed.toJson())) {
        throw const ApiException(
          'cart_changed',
          'Your cart changed. Review it before placing the order.',
        );
      }
      if (current.requestId != null) return current;
      final pending = Cart(
        current.cafeId,
        current.cafeName,
        current.lines,
        requestId: const Uuid().v4(),
        pickupDelay: delay,
      );
      await store.write(key, pending.toJson());
      return pending;
    });
    Future<void> finish({required bool clear}) => store.transaction(() async {
      final current = await read();
      if (current?.requestId != submission.requestId) return;
      if (clear) {
        await store.remove(key);
      } else {
        await store.write(
          key,
          Cart(
            submission.cafeId,
            submission.cafeName,
            submission.lines,
          ).toJson(),
        );
      }
    });
    try {
      final response = await api.request(
        '/v1/orders',
        body: submission.toJson(),
      );
      final orderId = response['orderId'] as String;
      await finish(clear: true);
      return orderId;
    } on ApiException catch (error) {
      if (const [
        'invalid',
        'cafe_unavailable',
        'cafe_closed',
        'price_changed',
        'item_unavailable',
      ].contains(error.code)) {
        await finish(clear: false);
      }
      rethrow;
    }
  }
}
