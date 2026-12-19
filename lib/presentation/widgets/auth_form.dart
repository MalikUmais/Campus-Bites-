import 'email_validator.dart';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'screen_body.dart';
import '../../app/spacing.dart';
import '../../app/router.dart';
import '../../data/accounts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'common_widgets.dart';
import 'primary_button.dart';

class AuthForm extends StatefulWidget {
  const AuthForm({super.key, this.signUp = false, this.staffTitle});
  final bool signUp;
  final String? staffTitle;

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _hide = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool _busy = false;
  String _feedback = '';
  Future<void> _submit({bool reset = false}) async {
    if (_busy) return;
    final email = _email.text.trim();
    if (reset && validateEmail(email) != null) {
      setState(() => _feedback = 'Enter your email address first.');
      return;
    }
    if (!reset && !_form.currentState!.validate()) return;
    setState(() { _busy=true; _feedback=''; });
    try {
      if(reset){
        await Accounts.auth.sendPasswordResetEmail(email:email);
        if(mounted)setState(()=>_feedback='Check your inbox for the password reset link.');
      } else if(widget.signUp){
        await Accounts.register(_name.text,email,_password.text);
      } else {
        await Accounts.auth.signInWithEmailAndPassword(email:email,password:_password.text);
      }
    } on FirebaseAuthException catch (error) {
        final code = error.code.startsWith('api-key-not-valid')
          ? 'invalid-api-key'
          : error.code;
        final message = switch (code) {
        'invalid-credential' || 'invalid-login-credentials' ||
        'wrong-password' || 'user-not-found' => reset
          ? 'If an account exists for that email, check your inbox for a reset link.'
          : 'Email or password not accepted. Check both fields or use Forgot password.',
        'operation-not-allowed' || 'configuration-not-found' =>
          'Check that Email/Password is enabled in the Firebase project configured for this app.',
        'invalid-api-key' || 'app-not-authorized' || 'unauthorized-domain' =>
          'Check the Firebase web configuration and whether it allows this site.',
        'network-request-failed' =>
          'Could not reach Firebase. Check your connection and try again.',
        'too-many-requests' => 'Too many attempts. Wait before trying again.',
        'user-disabled' => 'This account is disabled. Contact your Firebase project administrator.',
        'email-already-in-use' => 'This email is already registered. Log in or reset your password.',
        _ => (error.message?.trim().isNotEmpty == true && error.message?.trim() != 'Error')
          ? error.message!.trim()
          : 'Firebase could not complete this request.',
      };
        final feedback = reset && code == 'user-not-found'
          ? message
          : '$message ($code)';
      if (mounted) setState(() => _feedback = feedback);
    } finally{if(mounted)setState(()=>_busy=false);}
  }

  @override
  Widget build(BuildContext context) {
    final signUp = widget.signUp;
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.goNamed(AppRoute.welcome.name)),
        title: Text(widget.staffTitle ?? (signUp ? 'Sign up' : 'Log in')),
      ),
      body: SafeArea(
        bottom: false,
        child: Form(
          key: _form,
          child: ScreenBody(
            padding: const EdgeInsets.fromLTRB(Gap.m, Gap.m, Gap.m, Gap.l),
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: BrandMark(size: 54),
              ),
              const SizedBox(height: Gap.l),
              Text(
                widget.staffTitle ?? (signUp ? 'Create your account' : 'Welcome to Campus Bites'),
                style: theme.headlineMedium,
              ),
              const SizedBox(height: Gap.s),
              Text(
                signUp
                    ? 'Use your email to get started.'
                    : widget.staffTitle == null
                    ? 'Log in with your email to browse campus cafés.'
                    : 'Use the email address registered for your staff account.',
              ),
              const SizedBox(height: Gap.l),
              if (signUp) ...[
                const FieldLabel('Full name'),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'Enter your name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (value) =>
                      value!.trim().isEmpty ? 'Enter your full name' : null,
                ),
                const SizedBox(height: Gap.m),
              ],
              const FieldLabel('Email address'),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  hintText: 'name@example.com',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
                validator: validateEmail,
              ),
              const SizedBox(height: Gap.m),
              const FieldLabel('Password'),
              TextFormField(
                controller: _password,
                obscureText: _hide,
                textInputAction: signUp
                    ? TextInputAction.next
                    : TextInputAction.done,
                onFieldSubmitted: signUp ? null : (_) => _submit(),
                decoration: InputDecoration(
                  hintText: signUp
                      ? 'At least 6 characters'
                      : 'Enter your password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _hide ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => _hide = !_hide),
                    icon: Icon(
                      _hide
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) =>
                    value!.length < 6 ? 'Enter at least 6 characters' : null,
              ),
              if (signUp) ...[
                const SizedBox(height: Gap.m),
                const FieldLabel('Confirm password'),
                TextFormField(
                  controller: _confirm,
                  obscureText: _hide,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    hintText: 'Type your password again',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                  validator: (value) =>
                      value == _password.text ? null : 'Passwords must match',
                ),
                const SizedBox(height: Gap.l),
              ] else
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _busy ? null : () => _submit(reset: true),
                    child: const Text('Forgot password?'),
                  ),
                ),
              if (_feedback.isNotEmpty) Text(_feedback),
              PrimaryButton(
                onPressed: _busy ? null : () => _submit(),
                label: signUp ? 'Create account' : 'Log in',
              ),
              if (widget.staffTitle == null) Center(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      signUp
                          ? 'Already have an account?'
                          : 'New to Campus Bites?',
                    ),
                    TextButton(
                      onPressed: signUp
                          ? () => context.goNamed(AppRoute.login.name)
                          : () => context.pushNamed(AppRoute.signUp.name),
                      child: Text(signUp ? 'Log in' : 'Sign up'),
                    ),
                  ],
                ),
              ),

            ],
          ),
        ),
      ),
    );
  }
}
