import 'package:flutter/widgets.dart';

class AccountSession extends ChangeNotifier {
  AccountSession({required this.uid, required this.name, required this.email,
    this.persistName, this.persistNotifications});

  final String uid;
  final String email;
  final Future<void> Function(String)? persistName;
  final Future<void> Function(bool)? persistNotifications;
  String name;
  bool notifications = false;

  Future<void> saveName(String value) async {
    final trimmed = value.trim();
    await persistName?.call(trimmed);
    name = trimmed;
    notifyListeners();
  }

  Future<void> saveNotifications(bool enabled) async {
    await persistNotifications?.call(enabled);
    setNotifications(enabled);
  }

  void setNotifications(bool enabled) {
    if (notifications == enabled) return;
    notifications = enabled;
    notifyListeners();
  }
}

class SessionScope extends InheritedNotifier<AccountSession> {
  const SessionScope({super.key, required AccountSession session, required super.child})
    : super(notifier: session);

  static AccountSession of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SessionScope>()!.notifier!;
}
