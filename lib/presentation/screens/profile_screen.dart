import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/accounts.dart';

import '../widgets/screen_body.dart';
import '../../app/spacing.dart';
import '../../app/router.dart';
import '../../data/account_session.dart';
import '../../app/theme.dart';
import '../widgets/common_widgets.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context,WidgetRef ref) {
    final session = SessionScope.of(context);
    final access = ref.watch(accessProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ScreenBody(
        children: [
          Panel(
            color: context.campusColors.sage,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: context.campusColors.olive,
                  foregroundColor: context.campusColors.cream,
                  child: const Icon(Icons.person_outline_rounded, size: 31),
                ),
                const SizedBox(width: Gap.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(session.email),
                      SelectableText('Account ID: ${session.uid}'),
                      Text(access.when(
                        data: (role) => role.admin ? 'Super admin' : role.hutId != null ? 'Hut operator' : 'Customer',
                        loading: () => 'Checking account access',
                        error: (_, _) => 'Account access unavailable',
                      )),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.l),
          const FieldLabel('Account settings'),
          Panel(
            padding: const EdgeInsets.all(Gap.s),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_outlined),
                  title: const Text('Notification preference'),
                  value: session.notifications,
                  onChanged: (value) async {try{await session.saveNotifications(value);}catch(_){if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Could not save preference.')));}},
                ),
                const Divider(height: 1, indent: Gap.m, endIndent: Gap.m),
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  title: const Text('Edit profile'),
                  onTap: () => context.pushNamed(AppRoute.editProfile.name),
                ),
                const Divider(height: 1, indent: Gap.m, endIndent: Gap.m),
                ListTile(
                  leading: const Icon(Icons.help_outline_rounded),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  title: const Text('Help & about'),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'Campus Bites',
                    applicationIcon: const BrandMark(),
                    children: const [
                      Text(
                        'Campus café catalogue and availability.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.l),
          OutlinedButton.icon(
            onPressed: Accounts.authSignOut,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Log out'),
          ),
        ],
      ),
      bottomNavigationBar: const CampusNav(1),
    );
  }
}
