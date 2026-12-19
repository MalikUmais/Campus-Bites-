import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/screen_body.dart';
import '../../app/spacing.dart';
import '../../data/cafe.dart';
import '../../data/cafe_catalog.dart';
import '../../data/campus_api.dart';
import '../../data/menu_repository.dart';
import '../widgets/cafe_card.dart';
import '../widgets/cafe_catalog_status.dart';
import '../widgets/common_widgets.dart';
import 'menu_screens.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  String _query = '';
  bool _openOnly = false;
  bool _favoritesOnly = false;

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final catalog = ref.watch(cafeCatalogProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Search & filter'),
      ),
      body: ScreenBody(
        children: [
          TextField(
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'Search cafés or menu items',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: Gap.s),
          Wrap(
            spacing: Gap.s,
            children: [
              FilterChip(
                label: const Text('Open now'),
                selected: _openOnly,
                onSelected: (value) => setState(() => _openOnly = value),
              ),
              FilterChip(
                label: const Text('Favorites'),
                selected: _favoritesOnly,
                onSelected: (value) => setState(() => _favoritesOnly = value),
              ),
            ],
          ),
          const SizedBox(height: Gap.m),
          Text(
            query.isEmpty ? 'Cafés on campus' : 'Search results',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: Gap.s),
          catalog.when(
            loading: () => const CafeCatalogLoading(),
            error: (error, _) => CafeCatalogError(error),
            data: (cafes) {
              final eligible = cafes.where(
                (cafe) =>
                    (!_openOnly || cafe.open) &&
                    (!_favoritesOnly || cafe.favorite),
              ).toList();
              final results = eligible.where((cafe) => _matchesCafe(cafe, query));
              final menus = query.isEmpty || apiBaseUrl.isEmpty ? <String, AsyncValue<MenuResult>>{} : {
                for (final cafe in eligible.where((cafe) => cafe.published))
                  cafe.id: ref.watch(menuProvider(cafe.id)),
              };
              final items = [
                for (final cafe in eligible)
                  for (final item in menus[cafe.id]?.asData?.value.snapshot.items ?? [])
                    if (item.name.toLowerCase().contains(query) || item.category.toLowerCase().contains(query))
                      MenuItemTile(cafe, item),
              ];
              final loading = menus.values.any((menu) => menu.isLoading);
              return Column(
                children: [
                  if (results.isEmpty && items.isEmpty && !loading)
                    const Panel(child: Text('No results match your search.')),
                  for (final cafe in results)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Gap.s),
                      child: CafeCard(cafe),
                    ),
                  if (items.isNotEmpty) ...[
                    const FieldLabel('Menu items'),
                    if (menus.values.any((m) => m.asData?.value.cachedAt != null))
                      const Text('Some results are from cached menus.'),
                    ...items,
                  ],
                  if (loading) const LinearProgressIndicator(semanticsLabel: 'Searching menus'),
                  if (menus.values.any((menu) => menu.hasError)) TextButton(
                    onPressed: () {
                      for (final id in menus.keys) {
                        if (menus[id]!.hasError) ref.invalidate(menuProvider(id));
                      }
                    },
                    child: const Text('Retry menu search'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: const CampusNav(0),
    );
  }
}

bool _matchesCafe(Cafe cafe, String query) =>
    cafe.name.toLowerCase().contains(query) ||
    cafe.location.toLowerCase().contains(query);
