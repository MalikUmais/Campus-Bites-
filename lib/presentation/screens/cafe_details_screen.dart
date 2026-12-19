import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/spacing.dart';
import '../../data/accounts.dart';
import '../../data/cafe.dart';
import '../../data/cafe_catalog.dart';
import '../../data/campus_api.dart';
import '../widgets/cafe_delete.dart';
import '../widgets/common_widgets.dart';
import '../widgets/screen_body.dart';
import 'menu_screens.dart';

enum _CafeAction { edit, delete }

class CafeDetailsScreen extends ConsumerWidget {
  const CafeDetailsScreen(this.cafe, {super.key});
  final Cafe cafe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(accessProvider).asData?.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(cafe.name),
        actions: [
          if (access?.canEdit(cafe.id) == true)
            PopupMenuButton<_CafeAction>(
              tooltip: 'Café actions',
              onSelected: (action) async {
                if (action == _CafeAction.edit) {
                  context.pushNamed(AppRoute.editCafe.name, pathParameters: {'cafeId': cafe.id});
                  return;
                }
                if (!await confirmCafeDeletion(context, cafe) || !context.mounted) return;
                final messenger = ScaffoldMessenger.of(context);
                final repository = ref.read(cafeRepositoryProvider.future);
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.goNamed(AppRoute.home.name);
                }
                await deleteCafe(messenger, repository, cafe);
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: _CafeAction.edit, child: Text(access!.admin ? 'Edit café' : 'Change availability')),
                if (access.admin)
                  const PopupMenuItem(value: _CafeAction.delete, child: Text('Delete café')),
              ],
            ),
        ],
      ),
      body: ScreenBody(children: [
        Text(cafe.location, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: Gap.m),
        Wrap(spacing: Gap.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
          if (!cafe.published) const Tag('Draft'),
          Tag(cafe.open ? 'Open' : 'Closed'),
          Text(!cafe.open ? 'Pickup unavailable' : cafe.minutes > 0
              ? 'Pickup in about ${cafe.minutes} min' : 'Open for pickup'),
        ]),
        if (apiBaseUrl.isNotEmpty) ...[
          const SizedBox(height: Gap.m),
          Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
            if (access?.admin == true) OutlinedButton.icon(
              onPressed: () => context.pushNamed(AppRoute.manageMenu.name, pathParameters: {'cafeId': cafe.id}),
              icon: const Icon(Icons.restaurant_menu),
              label: const Text('Manage menu'),
            ),
            if (access?.canEdit(cafe.id) == true) OutlinedButton.icon(
              onPressed: () => context.pushNamed(AppRoute.hutOrders.name, pathParameters: {'cafeId': cafe.id}),
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('Hut orders'),
            ),
            if (access != null && !access.admin && access.hutId == null) OutlinedButton.icon(
              onPressed: () => context.pushNamed(AppRoute.cart.name),
              icon: const Icon(Icons.shopping_cart_outlined),
              label: const Text('Cart'),
            ),
          ]),
          const SizedBox(height: Gap.m),
          const FieldLabel('Menu'),
          CafeMenu(cafe),
        ],
      ]),
    );
  }
}
