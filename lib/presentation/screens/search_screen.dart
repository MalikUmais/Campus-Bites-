import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/screen_body.dart';
import '../../app/spacing.dart';
import '../../data/cafe.dart';
import '../../data/cafe_catalog.dart';
import '../widgets/cafe_card.dart';
import '../widgets/cafe_catalog_status.dart';
import '../widgets/common_widgets.dart';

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
              hintText: 'Search name or location',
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
              final results = cafes.where(
                (cafe) =>
                    (!_openOnly || cafe.open) &&
                    (!_favoritesOnly || cafe.favorite) &&
                    _matchesCafe(cafe, query),
              );
              return Column(
                children: [
                  if (results.isEmpty)
                    const Panel(child: Text('No cafés match your search.')),
                  for (final cafe in results)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Gap.s),
                      child: CafeCard(cafe),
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
