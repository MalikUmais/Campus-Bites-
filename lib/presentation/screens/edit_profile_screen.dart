import '../widgets/email_validator.dart';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../widgets/screen_body.dart';
import '../../app/spacing.dart';
import '../../data/demo_session.dart';
import '../widgets/common_widgets.dart';
import '../widgets/primary_button.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  final _form = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final session = context
        .getInheritedWidgetOfExactType<SessionScope>()!
        .notifier!;
    _name = TextEditingController(text: session.name);
    _email = TextEditingController(text: session.email);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit profile')),
    body: Form(
      key: _form,
      child: ScreenBody(
        children: [
          const FieldLabel('Full name'),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            validator: (value) =>
                value!.trim().isEmpty ? 'Enter your full name' : null,
          ),
          const SizedBox(height: Gap.m),
          const FieldLabel('Email address'),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            validator: validateEmail,
          ),
          const SizedBox(height: Gap.m),
          PrimaryButton(
            label: 'Save changes',
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              SessionScope.of(context).updateProfile(_name.text, _email.text);
              context.pop();
            },
          ),
        ],
      ),
    ),
  );
}
