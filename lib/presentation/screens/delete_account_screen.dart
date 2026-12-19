import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/spacing.dart';
import '../../data/campus_api.dart';
import '../../data/local_store.dart';
import '../widgets/screen_body.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final password = TextEditingController();
  bool busy = false;
  String? message;

  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  Future<void> delete() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.email == null || password.text.isEmpty) {
      setState(() => message = 'Enter your current password.');
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    final store = ref.read(localStoreProvider);
    final api = ref.read(campusApiProvider);
    try {
      await user!.reauthenticateWithCredential(
        EmailAuthProvider.credential(
          email: user.email!,
          password: password.text,
        ),
      );
      await user.getIdToken(true);
      await api.request('/v1/account/delete', body: {});
      try {
        await store.transaction(() async {
          await store.remove('cart:${user.uid}');
          await store.remove('catalog:${user.uid}');
        });
      } finally {
        await FirebaseAuth.instance.signOut();
      }
    } on FirebaseAuthException {
      if (mounted) {
        setState(
          () => message =
              'Could not verify your password. Check it and try again.',
        );
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => message = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => message = 'Deletion could not be confirmed. Try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Delete account')),
      body: ScreenBody(
        children: [
          const Text(
            'Your account, saved cafés, cart on this device, orders, and alert registrations will be removed. Outstanding orders will disappear from the hut queue.',
          ),
          const SizedBox(height: Gap.m),
          TextField(
            controller: password,
            obscureText: true,
            enabled: !busy,
            autofillHints: const [AutofillHints.password],
            decoration: const InputDecoration(labelText: 'Current password'),
          ),
          const SizedBox(height: Gap.m),
          if (message != null)
            Semantics(liveRegion: true, child: Text(message!)),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: busy ? null : delete,
            child: Text(
              busy ? 'Deleting account…' : 'Permanently delete my account',
            ),
          ),
        ],
      ),
    ),
  );
}
