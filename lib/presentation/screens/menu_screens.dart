import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/spacing.dart';
import '../../data/account_session.dart';
import '../../data/accounts.dart';
import '../../data/cafe.dart';
import '../../data/campus_api.dart';
import '../../data/cart_repository.dart';
import '../../data/menu_repository.dart';
import '../../domain/menu_item.dart';
import '../widgets/common_widgets.dart';
import '../widgets/screen_body.dart';

class CafeMenu extends ConsumerWidget {
  const CafeMenu(this.cafe, {super.key});
  final Cafe cafe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!cafe.published) {
      return const Text('Publish this café to show its menu to customers.');
    }
    return ref
        .watch(menuProvider(cafe.id))
        .when(
          loading: () => const Center(
            child: CircularProgressIndicator(semanticsLabel: 'Loading menu'),
          ),
          error: (_, _) => Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('The menu is unavailable.'),
                TextButton(
                  onPressed: () => ref.invalidate(menuProvider(cafe.id)),
                  child: const Text('Retry menu'),
                ),
              ],
            ),
          ),
          data: (result) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (result.cachedAt != null)
                const Text(
                  'Cached menu · Prices and availability may have changed.',
                ),
              TextButton(
                onPressed: () => ref.invalidate(menuProvider(cafe.id)),
                child: const Text('Refresh menu'),
              ),
              if (result.snapshot.items.isEmpty)
                const Panel(child: Text('No menu items are published yet.')),
              for (final item in result.snapshot.items)
                MenuItemTile(cafe, item),
            ],
          ),
        );
  }
}

class MenuItemTile extends StatelessWidget {
  const MenuItemTile(this.cafe, this.item, {super.key});
  final Cafe cafe;
  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    final price = item.portions
        .map((p) => p.priceMinor)
        .reduce((a, b) => a < b ? a : b);
    return ListTile(
      leading: const Icon(Icons.restaurant_outlined),
      title: Text(item.name),
      subtitle: Text(
        '${cafe.name} · ${item.category} · ${item.available ? formatPrice(price) : 'Unavailable'}',
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.pushNamed(
        AppRoute.item.name,
        pathParameters: {'cafeId': cafe.id, 'itemId': item.id},
      ),
    );
  }
}

class ItemScreen extends ConsumerWidget {
  const ItemScreen(this.cafe, this.itemId, {super.key});
  final Cafe cafe;
  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(cafe.name)),
    body: ScreenBody(
      children: [
        ref
            .watch(menuProvider(cafe.id))
            .when(
              loading: () => const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading menu item',
                ),
              ),
              error: (_, _) => OutlinedButton(
                onPressed: () => ref.invalidate(menuProvider(cafe.id)),
                child: const Text('Retry loading item'),
              ),
              data: (menu) {
                final item = menu.snapshot.items
                    .where((item) => item.id == itemId)
                    .firstOrNull;
                if (item == null) {
                  return const Panel(
                    child: Text('This menu item is unavailable.'),
                  );
                }
                return _ItemForm(
                  cafe,
                  item,
                  cached: menu.cachedAt != null,
                  key: ValueKey(item),
                );
              },
            ),
      ],
    ),
  );
}

class _ItemForm extends ConsumerStatefulWidget {
  const _ItemForm(this.cafe, this.item, {required this.cached, super.key});
  final Cafe cafe;
  final MenuItem item;
  final bool cached;

  @override
  ConsumerState<_ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends ConsumerState<_ItemForm> {
  final notes = TextEditingController();
  late MenuPortion portion = widget.item.portions.first;
  int quantity = 1;
  bool saving = false;
  String? error;

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> add() async {
    setState(() {
      saving = true;
      error = null;
    });
    final cart = ref.read(cartRepositoryProvider(SessionScope.of(context).uid));
    try {
      final existing = await cart.read();
      String? replace;
      if (existing != null &&
          existing.cafeId != widget.cafe.id &&
          existing.requestId == null) {
        if (!mounted) return;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Switch cafés?'),
            content: Text(
              'Replace the items from ${existing.cafeName} with this item?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep cart'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Replace cart'),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
        replace = existing.cafeId;
      }
      if (!mounted) return;
      await cart.add(
        widget.cafe.id,
        widget.cafe.name,
        CartLine(
          widget.item.id,
          widget.item.name,
          portion.name,
          portion.priceMinor,
          quantity,
          notes.text.trim(),
        ),
        replaceCafe: replace,
      );
      if (mounted) context.pushNamed(AppRoute.cart.name);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is ApiException
              ? e.message
              : 'The cart could not be saved. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(accessProvider).asData?.value;
    final canOrder =
        role != null &&
        !role.admin &&
        role.hutId == null &&
        widget.cafe.open &&
        widget.item.available;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.item.name,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        Text(widget.item.category),
        if (widget.item.description.isNotEmpty) Text(widget.item.description),
        if (widget.cached)
          const Text('Cached menu · Checkout requires an internet connection.'),
        if (!widget.item.available || !widget.cafe.open)
          const Text('Unavailable for ordering'),
        const SizedBox(height: Gap.m),
        DropdownButtonFormField<MenuPortion>(
          initialValue: portion,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Portion'),
          items: [
            for (final p in widget.item.portions)
              DropdownMenuItem(
                value: p,
                child: Text(
                  '${p.name} · ${formatPrice(p.priceMinor)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: saving ? null : (p) => setState(() => portion = p!),
        ),
        if (canOrder) ...[
          const SizedBox(height: Gap.m),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
                tooltip: 'Decrease quantity',
                onPressed: saving || quantity == 1
                    ? null
                    : () => setState(() => quantity--),
                icon: const Icon(Icons.remove),
              ),
              Text('Quantity $quantity'),
              IconButton(
                tooltip: 'Increase quantity',
                onPressed: saving || quantity == 20
                    ? null
                    : () => setState(() => quantity++),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          TextField(
            controller: notes,
            maxLength: 200,
            enabled: !saving,
            decoration: const InputDecoration(
              labelText: 'Customization notes (optional)',
            ),
          ),
          if (error != null) Semantics(liveRegion: true, child: Text(error!)),
          FilledButton(
            onPressed: saving ? null : add,
            child: Text(
              'Add to cart · ${formatPrice(portion.priceMinor * quantity)}',
            ),
          ),
        ],
      ],
    );
  }
}

class AdminMenuScreen extends ConsumerWidget {
  const AdminMenuScreen(this.cafe, {super.key});
  final Cafe cafe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final admin = ref.watch(accessProvider).asData?.value.admin == true;
    return Scaffold(
      appBar: AppBar(title: Text('Menu · ${cafe.name}')),
      body: ScreenBody(
        children: [
          if (!admin)
            const Text('Menu editing requires super admin access.')
          else ...[
            FilledButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => _MenuEditor(cafe.id),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add menu item'),
            ),
            const SizedBox(height: Gap.m),
            ref
                .watch(adminMenuProvider(cafe.id))
                .when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Loading menu',
                    ),
                  ),
                  error: (_, _) => TextButton(
                    onPressed: () => ref.invalidate(adminMenuProvider(cafe.id)),
                    child: const Text('Retry loading menu'),
                  ),
                  data: (items) => Column(
                    children: [
                      if (items.isEmpty) const Text('Add the first menu item.'),
                      for (final item in items)
                        ListTile(
                          title: Text(item.name),
                          subtitle: Text(
                            '${item.category} · ${item.published ? 'Published' : 'Draft'} · ${item.available ? 'Available' : 'Unavailable'}',
                          ),
                          trailing: const Icon(Icons.edit_outlined),
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => _MenuEditor(cafe.id, item: item),
                          ),
                        ),
                    ],
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

class _MenuEditor extends StatefulWidget {
  const _MenuEditor(this.cafeId, {this.item});
  final String cafeId;
  final MenuItem? item;

  @override
  State<_MenuEditor> createState() => _MenuEditorState();
}

class _MenuEditorState extends State<_MenuEditor> {
  late final name = TextEditingController(text: widget.item?.name);
  late final category = TextEditingController(text: widget.item?.category);
  late final description = TextEditingController(
    text: widget.item?.description,
  );
  late final portions = [
    for (final p
        in widget.item?.portions ??
            [const MenuPortion(name: 'Regular', priceMinor: 0)])
      (
        name: TextEditingController(text: p.name),
        price: TextEditingController(
          text: p.priceMinor == 0
              ? ''
              : (p.priceMinor / 100).toStringAsFixed(2),
        ),
      ),
  ];
  late bool published = widget.item?.published ?? false;
  late bool available = widget.item?.available ?? true;
  bool saving = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    category.dispose();
    description.dispose();
    for (final p in portions) {
      p.name.dispose();
      p.price.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    final names = <String>{};
    final values = <Map<String, Object>>[];
    for (final p in portions) {
      final label = p.name.text.trim();
      final input = p.price.text.trim();
      final price = RegExp(r'^\d{1,6}(\.\d{1,2})?$').hasMatch(input)
          ? (double.parse(input) * 100).round()
          : 0;
      if (label.isEmpty ||
          !names.add(label.toLowerCase()) ||
          price < 1 ||
          price > 10000000) {
        setState(
          () => error =
              'Enter a unique name and a valid PKR price for each portion.',
        );
        return;
      }
      values.add({'name': label, 'priceMinor': price});
    }
    if (name.text.trim().isEmpty || category.text.trim().isEmpty) {
      setState(() => error = 'Enter the item name and category.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await menuCollection(widget.cafeId).doc(widget.item?.id).set({
        'name': name.text.trim(),
        'category': category.text.trim(),
        'description': description.text.trim(),
        'portions': values,
        'published': published,
        'available': available,
      });
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error =
              'The item could not be saved. Check your connection and access.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.item == null ? 'Add menu item' : 'Edit menu item'),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: name,
          enabled: !saving,
          maxLength: 80,
          decoration: const InputDecoration(labelText: 'Item name'),
        ),
        TextField(
          controller: category,
          enabled: !saving,
          maxLength: 48,
          decoration: const InputDecoration(labelText: 'Category'),
        ),
        TextField(
          controller: description,
          enabled: !saving,
          maxLength: 500,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Description'),
        ),
        for (final (index, p) in portions.indexed) ...[
          const Divider(),
          TextField(
            controller: p.name,
            enabled: !saving,
            maxLength: 48,
            decoration: InputDecoration(labelText: 'Portion ${index + 1} name'),
          ),
          TextField(
            controller: p.price,
            enabled: !saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Price (PKR)'),
          ),
          if (portions.length > 1)
            TextButton(
              onPressed: saving
                  ? null
                  : () {
                      setState(() => portions.removeAt(index));
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        p.name.dispose();
                        p.price.dispose();
                      });
                    },
              child: const Text('Remove portion'),
            ),
        ],
        if (portions.length < 6)
          TextButton(
            onPressed: saving
                ? null
                : () => setState(() {
                    portions.add((
                      name: TextEditingController(),
                      price: TextEditingController(),
                    ));
                  }),
            child: const Text('Add portion'),
          ),
        SwitchListTile(
          title: const Text('Published'),
          value: published,
          onChanged: saving
              ? null
              : (value) => setState(() => published = value),
        ),
        SwitchListTile(
          title: const Text('Available'),
          value: available,
          onChanged: saving
              ? null
              : (value) => setState(() => available = value),
        ),
        if (error != null) Semantics(liveRegion: true, child: Text(error!)),
      ],
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: saving ? null : save,
        child: const Text('Save item'),
      ),
    ],
  );
}
