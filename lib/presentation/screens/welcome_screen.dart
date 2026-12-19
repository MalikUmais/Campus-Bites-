import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/screen_body.dart';
import '../../app/spacing.dart';
import '../../app/router.dart';
import '../widgets/common_widgets.dart';
import '../widgets/primary_button.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ScreenBody(
      centered: true,
      maxWidth: 420,
      padding: const EdgeInsets.all(Gap.l),
      children: [
        const Center(child: BrandMark(size: 80)),
        const SizedBox(height: Gap.l),
        Text(
          'Campus Bites',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: Gap.s),
        const Text(
          'Browse campus cafés and check availability.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Gap.l),
        PrimaryButton(
          label: 'Customer login',
          onPressed: () => context.pushNamed(AppRoute.login.name),
        ),
        OutlinedButton(
          onPressed: () => context.pushNamed(AppRoute.signUp.name),
          child: const Text('Create customer account'),
        ),
        TextButton(
          onPressed: () => context.pushNamed(AppRoute.login.name, queryParameters: {'portal': 'hut'}),
          child: const Text('Hut staff login'),
        ),
        TextButton(
          onPressed: () => context.pushNamed(AppRoute.login.name, queryParameters: {'portal': 'admin'}),
          child: const Text('Super admin login'),
        ),
      ],
    ),
  );
}
