import 'email_validator.dart';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'screen_body.dart';
import '../../app/spacing.dart';
import '../../app/router.dart';
import '../../data/demo_session.dart';
import 'common_widgets.dart';
import 'primary_button.dart';

class AuthForm extends StatefulWidget {
  const AuthForm({super.key, this.signUp = false});
  final bool signUp;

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

  void _enter() {
    if (!_form.currentState!.validate()) return;
    SessionScope.of(context).updateProfile(_name.text, _email.text);
    context.goNamed(AppRoute.home.name);
  }

  @override
  Widget build(BuildContext context) {
    final signUp = widget.signUp;
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(signUp ? 'Sign up' : 'Log in')),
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
                signUp ? 'Create your account' : 'Welcome to Campus Bites',
                style: theme.headlineMedium,
              ),
              const SizedBox(height: Gap.s),
              Text(
                signUp
                    ? 'Use your email to get started.'
                    : 'Log in with your email to order from campus cafés.',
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
                onFieldSubmitted: signUp ? null : (_) => _enter(),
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
                  onFieldSubmitted: (_) => _enter(),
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
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Forgot password?'),
                        content: const Text(
                          'Password reset will be available when account sign-in is connected.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                    ),
                    child: const Text('Forgot password?'),
                  ),
                ),
              PrimaryButton(
                onPressed: _enter,
                label: signUp ? 'Create account' : 'Log in',
              ),
              Center(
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
                          ? () => context.pop()
                          : () => context.pushNamed(AppRoute.signUp.name),
                      child: Text(signUp ? 'Log in' : 'Sign up'),
                    ),
                  ],
                ),
              ),
              if (!signUp)
                OutlinedButton.icon(
                  onPressed: () => context.goNamed(AppRoute.home.name),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                  label: const Text('Open cloud catalog'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
