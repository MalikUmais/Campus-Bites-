import 'package:flutter/widgets.dart';

import '../widgets/auth_form.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, this.staffTitle});
  final String? staffTitle;

  @override
  Widget build(BuildContext context) => AuthForm(staffTitle: staffTitle);
}
