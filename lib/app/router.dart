import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/cafe.dart';
import '../data/cafe_catalog.dart';
import '../presentation/screens/cafe_form_screen.dart';
import '../presentation/screens/edit_profile_screen.dart';
import '../presentation/screens/home_screen.dart';
import '../presentation/screens/cafe_details_screen.dart';
import '../presentation/screens/profile_screen.dart';
import '../presentation/screens/search_screen.dart';
import '../presentation/screens/unavailable_screen.dart';
import '../presentation/widgets/screen_body.dart';
import '../presentation/widgets/cafe_catalog_status.dart';

enum AppRoute {
  welcome,
  login,
  signUp,
  home,
  search,
  menu,
  addCafe,
  editCafe,
  profile,
  editProfile,
}

const _tabs = [AppRoute.home, AppRoute.profile];

void goToTab(BuildContext context, int index) =>
    context.goNamed(_tabs[index].name);

GoRouter createRouter() => GoRouter(
  initialLocation: '/home',
  redirect: (_, state) =>
      ['/', '/login', '/sign-up'].contains(state.uri.path) ? '/home' : null,
  errorBuilder: (_, _) => const UnavailableScreen(),
  routes: [
    GoRoute(
      path: '/home',
      name: AppRoute.home.name,
      builder: (_, _) => const HomeScreen(),
    ),
    GoRoute(
      path: '/search',
      name: AppRoute.search.name,
      builder: (_, _) => const SearchScreen(),
    ),
    GoRoute(
      path: '/cafes/new',
      name: AppRoute.addCafe.name,
      builder: (_, _) => const CafeFormScreen(),
    ),
    GoRoute(
      path: '/cafes/:cafeId/edit',
      name: AppRoute.editCafe.name,
      builder: (_, state) =>
          _cafeScreen(state, (cafe) => CafeFormScreen(cafe: cafe)),
    ),
    GoRoute(
      path: '/cafes/:cafeId',
      name: AppRoute.menu.name,
      builder: (_, state) => _cafeScreen(state, CafeDetailsScreen.new),
    ),
    GoRoute(
      path: '/profile',
      name: AppRoute.profile.name,
      builder: (_, _) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/profile/edit',
      name: AppRoute.editProfile.name,
      builder: (_, _) => const EditProfileScreen(),
    ),
  ],
);

Widget _cafeScreen(GoRouterState state, Widget Function(Cafe) build) =>
    Consumer(
      builder: (context, ref, _) {
        final id = state.pathParameters['cafeId'];
        if (id == null) return const UnavailableScreen(missingCafe: true);
        return ref
            .watch(cafeProvider(id))
            .when(
              loading: () => Scaffold(
                appBar: AppBar(title: const Text('Café')),
                body: const ScreenBody(children: [CafeCatalogLoading()]),
              ),
              error: (error, _) => Scaffold(
                appBar: AppBar(title: const Text('Café')),
                body: ScreenBody(children: [CafeCatalogError(error)]),
              ),
              data: (cafe) => cafe == null
                  ? const UnavailableScreen(missingCafe: true)
                  : build(cafe),
            );
      },
    );
