import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options.dart';
import 'app/account_gate.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'data/account_session.dart';
import 'data/mobile_alerts.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final options = DefaultFirebaseOptions.currentPlatform;
    if ([
      options.apiKey,
      options.appId,
      options.projectId,
      options.messagingSenderId,
    ].any((value) => value.isEmpty)) {
      throw StateError('Missing Firebase client configuration.');
    }
    await Firebase.initializeApp(options: options);
    const emulators = bool.fromEnvironment('USE_FIREBASE_EMULATORS');
    if (emulators) {
      const host = String.fromEnvironment(
        'FIREBASE_EMULATOR_HOST',
        defaultValue: '127.0.0.1',
      );
      await FirebaseAuth.instance.useAuthEmulator(
        host,
        const int.fromEnvironment(
          'FIREBASE_AUTH_EMULATOR_PORT',
          defaultValue: 9099,
        ),
      );
      FirebaseFirestore.instance.useFirestoreEmulator(
        host,
        const int.fromEnvironment(
          'FIRESTORE_EMULATOR_PORT',
          defaultValue: 8081,
        ),
      );
    }
    final pending = ValueNotifier<AlertLink?>(null);
    if (mobileAlertsSupported && !emulators) {
      FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => pending.value = alertLink(message),
      );
      unawaited(
        FirebaseMessaging.instance
            .getInitialMessage()
            .then((message) {
              if (message != null) pending.value = alertLink(message);
            })
            .catchError((Object _) {}),
      );
    }
    runApp(
      AccountGate(
        signedIn: (user) => ProviderScope(
          key: ValueKey(user.uid),
          child: CampusBitesApp(
            uid: user.uid,
            name: user.displayName ?? '',
            email: user.email ?? '',
            pendingAlert: pending,
          ),
        ),
      ),
    );
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              'Firebase could not start. Check the local Firebase configuration and restart the app.',
            ),
          ),
        ),
      ),
    );
  }
}

class CampusBitesApp extends ConsumerStatefulWidget {
  const CampusBitesApp({
    super.key,
    this.uid = '',
    this.name = '',
    this.email = '',
    this.pendingAlert,
  });
  final String uid, name, email;
  final ValueNotifier<AlertLink?>? pendingAlert;

  @override
  ConsumerState<CampusBitesApp> createState() => _CampusBitesAppState();
}

class _CampusBitesAppState extends ConsumerState<CampusBitesApp>
    with WidgetsBindingObserver {
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _preferences;
  StreamSubscription<String>? _registrations;
  StreamSubscription<RemoteMessage>? _foreground;
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final _session = AccountSession(
    uid: widget.uid,
    name: widget.name.isEmpty ? widget.email.split('@').first : widget.name,
    email: widget.email,
    persistName: widget.uid.isEmpty
        ? null
        : (name) => FirebaseAuth.instance.currentUser!.updateDisplayName(name),
    persistNotifications: widget.uid.isEmpty
        ? null
        : (value) => _settings.set({'notifications': value}),
  );
  DocumentReference<Map<String, dynamic>> get _settings => FirebaseFirestore
      .instance
      .collection('users')
      .doc(widget.uid)
      .collection('settings')
      .doc('preferences');
  @override
  void initState() {
    super.initState();
    if (widget.uid.isNotEmpty) {
      _preferences = _settings.snapshots().listen(
        (snap) {
          if (mounted) {
            _session.setNotifications(snap.data()?['notifications'] == true);
            _syncAlerts();
          }
        },
        onError: (Object error) {
          debugPrint('Could not restore notification preferences.');
        },
      );
      if (mobileAlertsSupported &&
          !const bool.fromEnvironment('USE_FIREBASE_EMULATORS')) {
        WidgetsBinding.instance.addObserver(this);
        widget.pendingAlert?.addListener(_openAlert);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openAlert();
        });
        _registrations = FirebaseMessaging.instance.onRegistered.listen((fid) {
          if (!_session.notifications || !mounted) return;
          unawaited(
            ref.read(mobileAlertsProvider).saveRegistration(fid).catchError((
              Object _,
            ) {
              debugPrint('Could not save the order alert registration.');
            }),
          );
        });
        _foreground = FirebaseMessaging.onMessage.listen((message) {
          final link = alertLink(message);
          if (!mounted || !_session.notifications || link?.uid != widget.uid) {
            return;
          }
          _messenger.currentState?.showSnackBar(
            SnackBar(
              content: const Text('Your order is ready for pickup.'),
              action: SnackBarAction(
                label: 'View order',
                onPressed: () => _goToOrder(link!.orderId),
              ),
            ),
          );
        });
      }
    }
  }

  late final _router = createRouter();

  void _goToOrder(String orderId) => _router.goNamed(
    AppRoute.order.name,
    pathParameters: {'orderId': orderId},
  );

  void _openAlert() {
    final link = widget.pendingAlert?.value;
    if (link?.uid == widget.uid) {
      widget.pendingAlert!.value = null;
      _goToOrder(link!.orderId);
    }
  }

  void _syncAlerts() {
    if (_session.notifications &&
        mobileAlertsSupported &&
        !const bool.fromEnvironment('USE_FIREBASE_EMULATORS')) {
      unawaited(
        ref.read(mobileAlertsProvider).sync().catchError((Object _) {
          debugPrint('Could not register this device for order alerts.');
        }),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncAlerts();
  }

  @override
  void dispose() {
    _preferences?.cancel();
    _registrations?.cancel();
    _foreground?.cancel();
    widget.pendingAlert?.removeListener(_openAlert);
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SessionScope(
    session: _session,
    child: MaterialApp.router(
      scaffoldMessengerKey: _messenger,
      title: 'Campus Bites',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      darkTheme: appDarkTheme,
      themeMode: ThemeMode.system,
      routerConfig: _router,
    ),
  );
}
