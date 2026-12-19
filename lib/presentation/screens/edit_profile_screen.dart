

import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/email_validator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../widgets/screen_body.dart';
import '../../app/spacing.dart';
import '../../data/account_session.dart';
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
  bool _saving=false;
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
            onPressed: _saving ? null : () async {
              if (!_form.currentState!.validate()) return;
              final session=SessionScope.of(context);
              final newEmail=_email.text.trim();
              final changed=newEmail != session.email;
              setState(()=>_saving=true);
              try {
                if(changed) await FirebaseAuth.instance.currentUser!.verifyBeforeUpdateEmail(newEmail);
                await session.saveName(_name.text);
                if(context.mounted){
                  if(changed) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Check the new inbox to confirm your email change.')));
                  context.pop();
                }
              } on FirebaseAuthException catch(e){
                if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.message ?? e.code)));
              } finally {if(mounted)setState(()=>_saving=false);}
            },
          ),
        ],
      ),
    ),
  );
}
