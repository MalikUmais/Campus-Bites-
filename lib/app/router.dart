import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/cafe.dart';
import '../data/cafe_catalog.dart';
import '../presentation/screens/cafe_form_screen.dart';
import '../presentation/screens/edit_profile_screen.dart';
import '../presentation/screens/delete_account_screen.dart';
import '../presentation/screens/home_screen.dart';
import '../presentation/screens/cafe_details_screen.dart';
import '../presentation/screens/profile_screen.dart';
import '../presentation/screens/menu_screens.dart';
import '../presentation/screens/order_screens.dart';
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
  deleteAccount,
  item,
  manageMenu,
  cart,
  checkout,
  confirmation,
  orders,
  order,
  hutOrders,
}

const _tabs = [AppRoute.home, AppRoute.profile];

void goToTab(BuildContext context, int index) =>
    context.goNamed(_tabs[index].name);

GoRouter createRouter({String? initialOrderId}) => GoRouter(
  initialLocation: initialOrderId == null ? '/home' : '/orders/${Uri.encodeComponent(initialOrderId)}',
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
      path: '/cafes/:cafeId/items/:itemId',
      name: AppRoute.item.name,
      builder: (_, state) => _cafeScreen(state,
        (cafe) => ItemScreen(cafe, state.pathParameters['itemId']!)),
    ),
    GoRoute(
      path: '/cafes/:cafeId/menu/edit',
      name: AppRoute.manageMenu.name,
      builder: (_, state) => _cafeScreen(state, AdminMenuScreen.new),
    ),
    GoRoute(
      path: '/cafes/:cafeId/orders',
      name: AppRoute.hutOrders.name,
      builder: (_, state) => OrdersScreen(hutId: state.pathParameters['cafeId']),
    ),
    GoRoute(path: '/cart', name: AppRoute.cart.name, builder: (_, _) => const CartScreen()),
    GoRoute(path: '/checkout', name: AppRoute.checkout.name, builder: (_, _) => const CartScreen(checkout: true)),
    GoRoute(path: '/orders', name: AppRoute.orders.name, builder: (_, _) => const OrdersScreen()),
    GoRoute(
      path: '/orders/:orderId',
      name: AppRoute.order.name,
      builder: (_, state) => OrderScreen(state.pathParameters['orderId']!),
    ),
    GoRoute(
      path: '/orders/:orderId/confirmed',
      name: AppRoute.confirmation.name,
      builder: (_, state) => OrderScreen(state.pathParameters['orderId']!, confirmation: true),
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
    GoRoute(
      path: '/profile/delete',
      name: AppRoute.deleteAccount.name,
      builder: (_, _) => const DeleteAccountScreen(),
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
