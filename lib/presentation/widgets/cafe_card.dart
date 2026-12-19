import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../data/cafe_catalog.dart';
import '../../data/cafe.dart';
import 'app_card.dart';
import 'cafe_feedback.dart';

class CafeCard extends ConsumerWidget {
  const CafeCard(this.cafe, {super.key});

  final Cafe cafe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    return AppCard(
      title: cafe.name,
      subtitle: '${cafe.location}\n${cafe.open ? 'Open' : 'Closed'}',
      leading: CircleAvatar(
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
        child: Text(cafe.initials),
      ),
      trailing: IconButton(
        tooltip: cafe.favorite
            ? 'Remove ${cafe.name} from favorites'
            : 'Favorite ${cafe.name}',
        isSelected: cafe.favorite,
        icon: const Icon(Icons.favorite_border),
        selectedIcon: Icon(Icons.favorite, color: colors.primary),
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          try {
            final repo = await ref.read(cafeRepositoryProvider.future);
            final result = await repo.setFavorite(cafe.id, !cafe.favorite);
            if (result.pending != null) {
              showCafeWriteResult(
                messenger,
                result,
                saved: 'Favorite updated',
                failed: 'Could not update favorite',
              );
            }
          } catch (error) {
            showCafeMessage(
              messenger,
              'Could not update favorite. ${cafeErrorMessage(error)}',
            );
          }
        },
      ),
      onTap: () => context.pushNamed(
        AppRoute.menu.name,
        pathParameters: {'cafeId': cafe.id},
      ),
    );
  }
}
