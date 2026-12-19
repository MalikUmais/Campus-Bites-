import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'app/account_gate.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'data/account_session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final options = DefaultFirebaseOptions.currentPlatform;
    if ([options.apiKey, options.appId, options.projectId, options.messagingSenderId]
        .any((value) => value.isEmpty)) {
      throw StateError('Missing Firebase client configuration.');
    }
    await Firebase.initializeApp(options: options);
    runApp(AccountGate(signedIn:(user)=>ProviderScope(key:ValueKey(user.uid),
      child:CampusBitesApp(uid:user.uid,name:user.displayName ?? '', email:user.email ?? ''))));
  } catch (_) {
    runApp(const MaterialApp(home:Scaffold(body:Center(child:Text('Firebase could not start. Check the local Firebase configuration and restart the app.')))));
  }
}

class CampusBitesApp extends StatefulWidget {
  const CampusBitesApp({super.key, this.uid='', this.name = '', this.email = ''});
  final String uid, name, email;

  @override
  State<CampusBitesApp> createState() => _CampusBitesAppState();
}

class _CampusBitesAppState extends State<CampusBitesApp> {
  StreamSubscription<DocumentSnapshot<Map<String,dynamic>>>? _preferences;
  late final _session = AccountSession(uid:widget.uid, name:widget.name.isEmpty ? widget.email.split('@').first : widget.name, email:widget.email,
    persistName:widget.uid.isEmpty ? null : (name)=>FirebaseAuth.instance.currentUser!.updateDisplayName(name),
    persistNotifications:widget.uid.isEmpty ? null : (value)=>_settings.set({'notifications':value}));
  DocumentReference<Map<String,dynamic>> get _settings => FirebaseFirestore.instance.collection('users').doc(widget.uid).collection('settings').doc('preferences');
  @override
  void initState(){
    super.initState();
    if(widget.uid.isNotEmpty) { _preferences=_settings.snapshots().listen((snap){
      if(mounted) _session.setNotifications(snap.data()?['notifications'] == true);
    }, onError:(Object error){debugPrint('Could not restore notification preferences.');}); }
  }
  late final _router = createRouter();

  @override
  void dispose() {
    _preferences?.cancel();
    _router.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
    child: SessionScope(
      session: _session,
      child: MaterialApp.router(
        title: 'Campus Bites',
        debugShowCheckedModeBanner: false,
        theme: appTheme,
        darkTheme: appDarkTheme,
        themeMode: ThemeMode.system,
        routerConfig: _router,
      ),
    ),
  );
}
