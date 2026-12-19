import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../widgets/common_widgets.dart';
import '../widgets/primary_button.dart';

class UnavailableScreen extends StatelessWidget {
  const UnavailableScreen({super.key, this.missingCafe = false});

  final bool missingCafe;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(missingCafe ? 'Café unavailable' : 'Page unavailable'),
    ),
    body: EmptyMessage(
      icon: Icons.search_off_outlined,
      title: missingCafe ? 'Café not found' : 'Page unavailable',
        message: missingCafe
          ? 'This café is no longer available or has not been published.'
          : 'This link does not point to an available page.',
      actions: [
        PrimaryButton(
          label: 'Back to home',
          onPressed: () => goToTab(context, 0),
        ),
      ],
    ),
  );
}
