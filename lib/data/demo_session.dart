import 'package:flutter/widgets.dart';

import 'sample_data.dart';

class DemoSession extends ChangeNotifier {
  String name = 'Jensen Huang';
  String email = 'name@example.com';
  bool notifications = true;
  static const serviceFee = 2;

  final cart = <CartLine>[];
  final orders = [...sampleOrders];

  int get count => cart.fold(0, (sum, line) => sum + line.quantity);
  int get subtotal =>
      cart.fold(0, (sum, line) => sum + line.unitPrice * line.quantity);
  int get total => subtotal + (cart.isEmpty ? 0 : serviceFee);
  Cafe? get cartCafe => cart.isEmpty ? null : cart.first.cafe;

  Iterable<DemoOrder> get active =>
      orders.where((order) => order.stage.index < OrderStage.completed.index);
  Iterable<DemoOrder> get past =>
      orders.where((order) => order.stage.index >= OrderStage.completed.index);

  void updateProfile(String newName, String newEmail) {
    if (newName.trim().isNotEmpty) name = newName.trim();
    if (newEmail.trim().isNotEmpty) email = newEmail.trim();
    notifyListeners();
  }

  void setNotifications(bool enabled) {
    notifications = enabled;
    notifyListeners();
  }

  void add(
    Cafe cafe,
    Food food,
    String size,
    String note,
    int quantity, {
    bool replaceCart = false,
  }) {
    if (replaceCart) cart.clear();
    final price = size == 'Half' ? (food.halfPrice ?? food.price) : food.price;
    for (final line in cart) {
      if (line.food == food &&
          line.cafe.id == cafe.id &&
          line.size == size &&
          line.note == note) {
        line.quantity += quantity;
        notifyListeners();
        return;
      }
    }
    cart.add(CartLine(food, cafe, size, note, price, quantity));
    notifyListeners();
  }

  void setQuantity(CartLine line, int quantity) {
    if (quantity < 1) {
      cart.remove(line);
    } else {
      line.quantity = quantity;
    }
    notifyListeners();
  }

  DemoOrder? placeOrder(String pickup, String payment) {
    final cafe = cartCafe;
    if (cafe == null) return null;
    final order = DemoOrder(
      orders.first.id + 1,
      cafe,
      total,
      pickup,
      payment,
      OrderStage.placed,
      'Just now',
    );
    orders.insert(0, order);
    cart.clear();
    notifyListeners();
    return order;
  }
}

class SessionScope extends InheritedNotifier<DemoSession> {
  const SessionScope({
    super.key,
    required DemoSession session,
    required super.child,
  }) : super(notifier: session);

  static DemoSession of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SessionScope>()!.notifier!;
}
