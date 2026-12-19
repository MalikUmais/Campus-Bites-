import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../widgets/screen_body.dart';
import '../../app/spacing.dart';
import '../../app/router.dart';
import '../../data/sample_data.dart';
import '../../data/cafe_catalog.dart';
import '../widgets/cafe_delete.dart';
import '../../data/demo_session.dart';
import '../../app/theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/primary_button.dart';

enum _MenuState {
  normal('Normal'),
  loading('Loading'),
  empty('Empty'),
  error('Error');

  const _MenuState(this.label);
  final String label;
}

enum _CafeAction { edit, delete }

class MenuScreen extends ConsumerStatefulWidget {
  const MenuScreen(this.cafe, {super.key, this.initialQuery = ''});
  final Cafe cafe;
  final String initialQuery;

  @override
  ConsumerState<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends ConsumerState<MenuScreen> {
  late final _search = TextEditingController(text: widget.initialQuery);
  String _category = 'All';
  bool _showMore = false;
  _MenuState? _previewState;
  late String _query = widget.initialQuery;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _retry() async {
    setState(() => _previewState = _MenuState.loading);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted || _previewState != _MenuState.loading) return;
    setState(() => _previewState = null);
  }

  Future<void> _delete() async {
    final cafe = widget.cafe;
    if (!await confirmCafeDeletion(context, cafe) || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final catalog = ref.read(cafeRepositoryProvider.future);
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoute.home.name);
    }
    await deleteCafe(messenger, catalog, cafe);
  }

  @override
  Widget build(BuildContext context) {
    final cafe = widget.cafe;
    final demo = SessionScope.of(context);
    final menu = menus[cafe.id] ?? const [];
    final state =
        _previewState ??
        (cafe.open && menu.isNotEmpty ? _MenuState.normal : _MenuState.empty);
    final query = _query.trim().toLowerCase();
    final results = menu
        .where(
          (food) =>
              (_category == 'All' || food.category == _category) &&
              ('${food.name} ${food.description}'.toLowerCase().contains(
                query,
              )),
        )
        .toList();
    final visible = _showMore ? results : results.take(3);
    final Widget body;
    switch (state) {
      case _MenuState.empty:
        body = EmptyMessage(
          icon: Icons.shopping_basket_outlined,
          title: 'No items right now',
          message: cafe.open
              ? '${cafe.name} · ${cafe.location} · Open for pickup. No menu items yet.'
              : '${cafe.name} · ${cafe.location} · Pickup unavailable',
          actions: [
            OutlinedButton(
              onPressed: () => goToTab(context, 0),
              child: const Text('Back to cafés'),
            ),
          ],
        );
      case _MenuState.error:
        body = EmptyMessage(
          icon: Icons.wifi_off_rounded,
          title: 'Couldn’t load the menu',
          message: 'Check your connection and try again.',
          actions: [
            PrimaryButton(label: 'Retry', onPressed: _retry),
            TextButton(
              onPressed: () => goToTab(context, 0),
              child: const Text('Back to cafés'),
            ),
          ],
        );
      case _MenuState.loading:
      case _MenuState.normal:
        body = ScreenBody(
          children: [
            Text(cafe.name, style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: Gap.s),
            Wrap(
              spacing: Gap.s,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Tag(cafe.open ? 'Open' : 'Closed'),
                Text(
                  cafe.open
                      ? (cafe.minutes > 0
                            ? 'Pickup in about ${cafe.minutes} min'
                            : 'Open for pickup')
                      : 'Pickup unavailable',
                ),
              ],
            ),
            const SizedBox(height: Gap.m),
            TextField(
              controller: _search,
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'Search this menu',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: Gap.s),
            Wrap(
              spacing: Gap.s,
              children: [
                for (final category in ['All', 'Drinks', 'Snacks', 'Meals'])
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text(category),
                    selectedColor: context.campusColors.clay,
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
            const SizedBox(height: Gap.s),
            if (state == _MenuState.loading) ...[
              for (var index = 0; index < 3; index++) ...[
                const _MenuSkeleton(),
                const SizedBox(height: Gap.s),
              ],
              const SizedBox(height: Gap.s),
              const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading menu',
                ),
              ),
              const SizedBox(height: Gap.s),
              const Center(child: Text('Loading menu…')),
            ] else ...[
              if (results.isEmpty)
                const Panel(child: Text('No items match your search.')),
              for (final food in visible) ...[
                _FoodCard(cafe, food),
                const SizedBox(height: Gap.s),
              ],
              if (results.length > 3)
                Center(
                  child: TextButton.icon(
                    onPressed: () => setState(() => _showMore = !_showMore),
                    icon: Icon(
                      _showMore ? Icons.expand_less : Icons.expand_more,
                    ),
                    label: Text(
                      _showMore ? 'Show fewer items' : 'View more items',
                    ),
                  ),
                ),
            ],
          ],
        );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(state == _MenuState.empty ? cafe.name : 'Café menu'),
        actions: [
          PopupMenuButton<_MenuState>(
            tooltip: 'Preview menu states',
            onSelected: (selected) => setState(() {
              _previewState = selected == _MenuState.normal ? null : selected;
            }),
            itemBuilder: (context) => [
              for (final state in _MenuState.values)
                PopupMenuItem(value: state, child: Text(state.label)),
            ],
          ),
          PopupMenuButton<_CafeAction>(
            tooltip: 'Café actions',
            icon: const Icon(Icons.more_horiz),
            onSelected: (action) {
              switch (action) {
                case _CafeAction.edit:
                  context.pushNamed(
                    AppRoute.editCafe.name,
                    pathParameters: {'cafeId': cafe.id},
                  );
                case _CafeAction.delete:
                  _delete();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: _CafeAction.edit, child: Text('Edit café')),
              PopupMenuItem(
                value: _CafeAction.delete,
                child: Text('Delete café'),
              ),
            ],
          ),
          const CartButton(),
        ],
      ),
      body: body,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (demo.count > 0 && state == _MenuState.normal)
            BottomAction(
              child: FilledButton(
                onPressed: () => goToTab(context, 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: Text('View cart · ${demo.count} items')),
                    Text(money(demo.subtotal)),
                  ],
                ),
              ),
            ),
          const CampusNav(0),
        ],
      ),
    );
  }
}

class _MenuSkeleton extends StatelessWidget {
  const _MenuSkeleton();

  @override
  Widget build(BuildContext context) => Panel(
    child: Row(
      children: [
        Container(
          width: 55,
          height: 50,
          decoration: BoxDecoration(
            color: context.campusColors.oat,
            borderRadius: BorderRadius.circular(9),
          ),
        ),
        const SizedBox(width: Gap.s),
        Expanded(
          flex: 7,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 125,
                height: 10,
                color: context.campusColors.oat,
              ),
              const SizedBox(height: Gap.s),
              Container(width: 82, height: 8, color: context.campusColors.oat),
            ],
          ),
        ),
      ],
    ),
  );
}

class _FoodCard extends StatelessWidget {
  const _FoodCard(this.cafe, this.food);
  final Cafe cafe;
  final Food food;

  @override
  Widget build(BuildContext context) {
    void details() => context.pushNamed(
      AppRoute.item.name,
      pathParameters: {'cafeId': cafe.id, 'itemId': food.id},
    );
    return Material(
      color: context.campusColors.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: context.campusColors.lineColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: details,
        child: Padding(
          padding: const EdgeInsets.all(Gap.s),
          child: Row(
            children: [
              Flexible(child: FoodPlaceholder(foodId: food.id)),
              const SizedBox(width: Gap.s),
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      food.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      food.description,
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      money(food.price),
                      style: TextStyle(
                        color: context.campusColors.rust,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Customize ${food.name}',
                onPressed: details,
                style: IconButton.styleFrom(
                  backgroundColor: context.campusColors.clay,
                  foregroundColor: context.campusColors.rust,
                ),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
