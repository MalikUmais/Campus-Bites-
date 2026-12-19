import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/spacing.dart';
import '../../data/accounts.dart';
import '../../data/cafe.dart';
import '../../data/cafe_catalog.dart';
import '../../data/account_session.dart';
import '../../data/campus_api.dart';
import '../../data/orders.dart';
import '../widgets/cafe_card.dart';
import '../widgets/cafe_catalog_status.dart';
import '../widgets/cafe_delete.dart';
import '../widgets/common_widgets.dart';
import '../widgets/screen_body.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(accessProvider).asData?.value;
    final admin = access?.admin ?? false;
    final cafes = ref.watch(cafeCatalogProvider);
    final session = SessionScope.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Row(
          children: [
            BrandMark(),
            SizedBox(width: Gap.s),
            Flexible(
              child: Text('Campus Bites', overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
      body: ScreenBody(
        maxWidth: 960,
        children: [
          Text(
            admin ? 'Hut management' : access?.hutId != null ? 'Hut staff' : 'Hi, ${session.name.split(' ').first}',
            style: theme.textTheme.headlineLarge,
          ),
          const SizedBox(height: Gap.s),
          const Text('Find your next meal on campus.'),
          const SizedBox(height: Gap.m),
          Wrap(
            spacing: Gap.s,
            runSpacing: Gap.s,
            children: [
              OutlinedButton.icon(
                onPressed: () => context.pushNamed(AppRoute.search.name),
                icon: const Icon(Icons.search_rounded),
                label: const Text('Search cafés'),
              ),
              if (admin) FilledButton.icon(
                onPressed: () => context.pushNamed(AppRoute.addCafe.name),
                icon: const Icon(Icons.add),
                label: const Text('Add café'),
              ),
              if (apiBaseUrl.isNotEmpty && access != null && !admin && access.hutId == null) ...[
                OutlinedButton.icon(
                  onPressed: () => context.pushNamed(AppRoute.cart.name),
                  icon: const Icon(Icons.shopping_cart_outlined),
                  label: const Text('Cart'),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.pushNamed(AppRoute.orders.name),
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: const Text('My orders'),
                ),
              ],
            ],
          ),
          if (apiBaseUrl.isNotEmpty && access != null && !admin && access.hutId == null)
            if (ref.watch(orderListProvider((field: 'ownerUid', id: session.uid)))
                .asData?.value.where((order) => order.status != OrderStatus.collected).firstOrNull
                case final latest?) ...[
              const SizedBox(height: Gap.m),
              Panel(child: ListTile(
                title: Text(latest.cafeName),
                subtitle: Text('Order ${latest.status.label.toLowerCase()}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.pushNamed(AppRoute.order.name, pathParameters: {'orderId': latest.id}),
              )),
            ],
          if (access?.hutId case final hutId?) ...[
            const SizedBox(height: Gap.m),
            FilledButton.icon(
              onPressed: () => context.pushNamed(AppRoute.menu.name, pathParameters: {'cafeId': hutId}),
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('My assigned hut'),
            ),
            if (apiBaseUrl.isNotEmpty) OutlinedButton.icon(
              onPressed: () => context.pushNamed(AppRoute.hutOrders.name, pathParameters: {'cafeId': hutId}),
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('Hut orders'),
            ),
          ],
          const SizedBox(height: Gap.l),
          Text('Cafés on campus', style: theme.textTheme.headlineMedium),
          const SizedBox(height: Gap.m),
          cafes.when(
            loading: () => const CafeCatalogLoading(),
            error: (error, _) => CafeCatalogError(error),
            data: (rows) => rows.isEmpty
                ? Panel(
                    child: Text(admin ? 'No cafés yet. Tap Add café to add one.' : 'No published cafés yet.'),
                  )
                : _CafeGrid(rows),
          ),
        ],
      ),
      bottomNavigationBar: const CampusNav(0),
    );
  }
}

class _CafeGrid extends ConsumerWidget {
  const _CafeGrid(this.cafes);
  final List<Cafe> cafes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 864
            ? 3
            : constraints.maxWidth >= 544
            ? 2
            : 1;
        final cardWidth =
            (constraints.maxWidth - Gap.m * (columns - 1)) / columns;
        return Wrap(
          spacing: Gap.m,
          runSpacing: Gap.m,
          children: [
            for (final cafe in cafes)
              SizedBox(
                key: ValueKey(cafe.id),
                width: cardWidth,
                child: Dismissible(
                  key: ValueKey('delete-${cafe.id}'),
                  direction: ref.watch(accessProvider).asData?.value.admin == true ? DismissDirection.endToStart : DismissDirection.none,
                  confirmDismiss: (_) async {
                    if (await confirmCafeDeletion(context, cafe) &&
                        context.mounted) {
                      await deleteCafe(
                        ScaffoldMessenger.of(context),
                        ref.read(cafeRepositoryProvider.future),
                        cafe,
                      );
                    }
                    // The repository stream removes the card when the delete is applied.
                    return false;
                  },
                  background: ColoredBox(
                    color: colors.errorContainer,
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Padding(
                        padding: const EdgeInsets.all(Gap.m),
                        child: Icon(
                          Icons.delete_outline,
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ),
                  ),
                  child: CafeCard(cafe),
                ),
              ),
          ],
        );
      },
    );
  }
}
