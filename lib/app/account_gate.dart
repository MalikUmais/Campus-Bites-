import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../data/accounts.dart';
import '../presentation/screens/login_screen.dart';
import '../presentation/screens/sign_up_screen.dart';
import '../presentation/screens/welcome_screen.dart';
import 'theme.dart';

class AccountGate extends StatefulWidget {
  const AccountGate({super.key, required this.signedIn, this.userChanges});
  final Widget Function(User user) signedIn;
  final Stream<User?>? userChanges;
  @override
  State<AccountGate> createState() => _AccountGateState();
}

class _AccountGateState extends State<AccountGate> {
  late final events = widget.userChanges ?? Accounts.auth.userChanges();
  late final router = GoRouter(routes: [
    GoRoute(path:'/', name:'welcome', builder: (_, _) => const WelcomeScreen()),
    GoRoute(path:'/login', name:'login', builder: (_, state) => LoginScreen(
      staffTitle: switch (state.uri.queryParameters['portal']) {
        'hut' => 'Hut staff login',
        'admin' => 'Super admin login',
        _ => null,
      },
    )),
    GoRoute(path:'/sign-up', name:'signUp', builder: (_, _) => const SignUpScreen()),
  ], redirect: (_, state) => ['/', '/login','/sign-up'].contains(state.uri.path) ? null : '/');
  @override
  void dispose(){router.dispose(); super.dispose();}
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream:events, builder: (_, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return MaterialApp(
          theme: appTheme, darkTheme: appDarkTheme,
          home: const Scaffold(body: Center(child: CircularProgressIndicator())),
        );
      }
      final user = snapshot.data;
      if(user == null || user.isAnonymous) return MaterialApp.router(theme:appTheme, darkTheme:appDarkTheme, routerConfig:router);
      if (!user.emailVerified) {
        return MaterialApp(theme: appTheme, darkTheme: appDarkTheme,
          home: VerificationScreen(email: user.email ?? ''));
      }
      return widget.signedIn(user);
    });
}

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key, required this.email});
  final String email;
  @override
  State<VerificationScreen> createState()=>_VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen>{
  bool busy=false;
  String message='';
  Future<void> run(Future<void> Function() action,String feedback) async {
    setState(()=>busy=true);
    try {await action(); if(mounted)setState(()=>message=feedback);}
    on FirebaseAuthException catch(e){if(mounted)setState(()=>message=e.message ?? e.code);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Verify email')),body:Center(child:ListView(
    shrinkWrap:true,padding:const EdgeInsets.all(24),children:[
      Text('Open the verification link sent to ${widget.email}, then check again.'),
      FilledButton(onPressed:busy?null:()=>run(Accounts.refreshVerification,'Verification is still pending.'),child:const Text('I verified my email')),
      TextButton(onPressed:busy?null:()=>run(()=>Accounts.auth.currentUser!.sendEmailVerification(),'Verification email sent.'),child:const Text('Resend verification email')),
      TextButton(onPressed:busy?null:()=>run(Accounts.auth.signOut,''),child:const Text('Sign out')),
      Text(message),
    ])));
}
