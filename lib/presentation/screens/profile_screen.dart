import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/accounts.dart';
import '../../data/campus_api.dart';
import '../../data/mobile_alerts.dart';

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
                      if (access.asData?.value.admin == true)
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
                  title: const Text('Ready notifications'),
                  subtitle: const Text('Mobile order alerts'),
                  value: session.notifications,
                  onChanged: session.uid.isEmpty ? null : (value) async {
                    final alerts = ref.read(mobileAlertsProvider);
                    try {
                      if (value && !await alerts.requestPermission()) {
                        throw const ApiException('permission', 'Allow notifications in the device settings to receive Ready alerts.');
                      }
                      await session.saveNotifications(value);
                      if (value) {
                        await alerts.sync();
                      } else {
                        await alerts.unregister();
                      }
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(error is ApiException ? error.message : 'Could not update device alerts.'),
                      ));
                      }
                    }
                  },
                ),
                const Divider(height: 1, indent: Gap.m, endIndent: Gap.m),
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  title: const Text('Edit profile'),
                  onTap: () => context.pushNamed(AppRoute.editProfile.name),
                ),
                if (apiBaseUrl.isNotEmpty && access.asData?.value.admin != true)
                  ListTile(
                    leading: const Icon(Icons.delete_outline),
                    title: const Text('Delete account'),
                    onTap: () => context.pushNamed(AppRoute.deleteAccount.name),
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
            onPressed: () async {
              session.setNotifications(false);
              try {
                await ref.read(mobileAlertsProvider).unregister();
              } catch (_) {
                // Logging out is available even when the service is offline.
              }
              await Accounts.authSignOut();
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Log out'),
          ),
        ],
      ),
      bottomNavigationBar: const CampusNav(1),
    );
  }
}
