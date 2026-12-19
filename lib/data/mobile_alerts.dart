import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'campus_api.dart';
import 'local_store.dart';

bool get mobileAlertsSupported =>
    !kIsWeb &&
    const [
      TargetPlatform.android,
      TargetPlatform.iOS,
    ].contains(defaultTargetPlatform);

typedef AlertLink = ({String uid, String orderId});

AlertLink? alertLink(RemoteMessage? message) {
  final uid = message?.data['ownerUid'];
  final id = message?.data['orderId'];
  if (uid is! String || id is! String || !Uuid.isValidUUID(fromString: id)) {
    return null;
  }
  return (uid: uid, orderId: id);
}

final mobileAlertsProvider = Provider<MobileAlerts>(
  (ref) =>
      MobileAlerts(ref.watch(localStoreProvider), ref.watch(campusApiProvider)),
);

class MobileAlerts {
  MobileAlerts(this.store, this.api);
  final LocalStore store;
  final CampusApi api;

  Future<String> _installation() async {
    const key = 'push-installation';
    return store.transaction(() async {
      final stored = await store.read(key);
      if (stored != null) return stored.body.replaceAll('"', '');
      final id = const Uuid().v4();
      await store.write(key, id);
      return id;
    });
  }

  Future<bool> requestPermission() async {
    if (!mobileAlertsSupported) return true;
    final settings = await FirebaseMessaging.instance.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  Future<void> sync() async {
    if (!mobileAlertsSupported || apiBaseUrl.isEmpty) return;
    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.getNotificationSettings();
    if (settings.authorizationStatus != AuthorizationStatus.authorized &&
        settings.authorizationStatus != AuthorizationStatus.provisional) {
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        await messaging.getAPNSToken() == null) {
      return;
    }
    await messaging.register();
  }

  Future<void> saveRegistration(String fid) async {
    await api.request(
      '/v1/devices',
      body: {'installation': await _installation(), 'fid': fid},
    );
  }

  Future<void> unregister() async {
    if (!mobileAlertsSupported || apiBaseUrl.isEmpty) return;
    try {
      await api.request(
        '/v1/devices',
        body: {'installation': await _installation()},
      );
    } finally {
      await FirebaseMessaging.instance.unregister();
    }
  }
}
