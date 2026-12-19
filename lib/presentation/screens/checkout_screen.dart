import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../widgets/screen_body.dart';
import '../../app/spacing.dart';
import '../../app/router.dart';
import '../../data/sample_data.dart';
import '../../data/demo_session.dart';
import '../../data/cafe_catalog.dart';
import '../../app/theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/cafe_catalog_status.dart';
import '../widgets/primary_button.dart';
import '../widgets/summary_line.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  static const _payments = ['Cash on pickup', 'Card', 'Online wallet'];
  int _payment = 0;
  TimeOfDay? _scheduled;

  Future<void> _chooseTime() async {
    final choice = await showTimePicker(
      context: context,
      initialTime: _scheduled ?? const TimeOfDay(hour: 12, minute: 30),
    );
    if (choice != null && mounted) setState(() => _scheduled = choice);
  }

  void _placeOrder(DemoSession demo, String pickup) {
    final order = demo.placeOrder(pickup, _payments[_payment]);
    if (order == null) return;
    context.pushReplacementNamed(
      AppRoute.confirmation.name,
      pathParameters: {'orderId': '${order.id}'},
    );
  }

  @override
  Widget build(BuildContext context) {
    final demo = SessionScope.of(context);
    final cafe = demo.cartCafe;
    if (cafe == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: const EmptyMessage(
          icon: Icons.shopping_bag_outlined,
          title: 'Your cart is empty',
          message: 'Add items before checking out.',
        ),
      );
    }
    final listedCafe = ref.watch(cafeProvider(cafe.id));
    if (listedCafe.isLoading || listedCafe.hasError) {
      return Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: ScreenBody(
          children: [
            if (listedCafe.isLoading)
              const CafeCatalogLoading()
            else
              CafeCatalogError(listedCafe.error!),
          ],
        ),
      );
    }
    if (listedCafe.asData?.value?.open != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: EmptyMessage(
          icon: Icons.storefront_outlined,
          title: 'Pickup unavailable',
          message: 'Choose an open café to place an order.',
          actions: [
            PrimaryButton(
              label: 'Back to cafés',
              onPressed: () => goToTab(context, 0),
            ),
          ],
        ),
      );
    }
    final pickup =
        _scheduled?.format(context) ??
        (cafe.minutes > 0
            ? 'In about ${cafe.minutes} min'
            : 'As soon as possible');
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: ScreenBody(
        children: [
          const FieldLabel('Pickup from'),
          Panel(
            child: Row(
              children: [
                Icon(
                  Icons.storefront_outlined,
                  color: context.campusColors.olive,
                ),
                const SizedBox(width: Gap.s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cafe.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(cafe.location),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.m),
          const FieldLabel('Pickup time'),
          Panel(
            padding: const EdgeInsets.all(Gap.s),
            child: Column(
              children: [
                _Option(
                  label: 'As soon as possible',
                  subtitle: cafe.minutes > 0
                      ? 'About ${cafe.minutes} min'
                      : 'Pickup time set by the café',
                  selected: _scheduled == null,
                  onTap: () => setState(() => _scheduled = null),
                ),
                _Option(
                  label: 'Choose a time',
                  subtitle:
                      _scheduled?.format(context) ?? 'Schedule your pickup',
                  selected: _scheduled != null,
                  onTap: _chooseTime,
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.m),
          const FieldLabel('Payment'),
          Panel(
            padding: const EdgeInsets.all(Gap.s),
            child: Column(
              children: [
                for (var index = 0; index < _payments.length; index++)
                  _Option(
                    label: _payments[index],
                    selected: _payment == index,
                    subtitle: [
                      'Pay at the café',
                      'Demo payment',
                      'Easypaisa or similar',
                    ][index],
                    onTap: () => setState(() => _payment = index),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomAction(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SummaryLine('${demo.count} items', money(demo.total), strong: true),
            const SizedBox(height: Gap.s),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: 'Place demo order',
                onPressed: () => _placeOrder(demo, pickup),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });
  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    selected: selected,
    onTap: onTap,
    leading: Icon(
      selected ? Icons.radio_button_checked : Icons.radio_button_off,
      color: selected ? context.campusColors.rust : context.campusColors.muted,
    ),
    title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    subtitle: subtitle == null ? null : Text(subtitle!),
  );
}
