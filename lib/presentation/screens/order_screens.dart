import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../app/router.dart';
import '../../app/spacing.dart';
import '../../data/account_session.dart';
import '../../data/accounts.dart';
import '../../data/cafe_catalog.dart';
import '../../data/campus_api.dart';
import '../../data/cart_repository.dart';
import '../../data/orders.dart';
import '../../domain/menu_item.dart';
import '../widgets/common_widgets.dart';
import '../widgets/screen_body.dart';

String _message(Object error, String fallback) =>
    error is ApiException ? error.message : fallback;
String _date(BuildContext context, DateTime time) {
  final local = time.toLocal();
  final format = MaterialLocalizations.of(context);
  return '${format.formatShortDate(local)} · ${format.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
}

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key, this.checkout = false});
  final bool checkout;

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  bool busy = false;
  bool review = false;
  String? notice;
  int pickupDelay = 0;

  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      notice = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) {
        setState(() {
          notice = _message(error, 'The cart could not be updated. Try again.');
          review =
              error is ApiException &&
              const ['price_changed', 'item_unavailable'].contains(error.code);
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = SessionScope.of(context).uid;
    final repository = ref.watch(cartRepositoryProvider(uid));
    return Scaffold(
      appBar: AppBar(title: Text(widget.checkout ? 'Checkout' : 'Cart')),
      body: ScreenBody(
        children: [
          if (notice != null) Semantics(liveRegion: true, child: Text(notice!)),
          ref
              .watch(cartProvider(uid))
              .when(
                loading: () => const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Loading cart',
                  ),
                ),
                error: (_, _) => TextButton(
                  onPressed: () => ref.invalidate(cartProvider(uid)),
                  child: const Text('Retry cart'),
                ),
                data: (cart) {
                  if (cart == null) {
                    return const Panel(child: Text('Your cart is empty.'));
                  }
                  final locked = cart.requestId != null;
                  final cafe = ref
                      .watch(cafeProvider(cart.cafeId))
                      .asData
                      ?.value;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        cart.cafeName,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      if (cafe != null) Text(cafe.location),
                      const SizedBox(height: Gap.m),
                      Panel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final line in cart.lines) ...[
                              Text(
                                '${line.quantity} × ${line.name} · ${line.portion}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (line.notes.isNotEmpty) Text(line.notes),
                              Text(
                                formatPrice(line.priceMinor * line.quantity),
                              ),
                              if (!widget.checkout && !locked)
                                Wrap(
                                  children: [
                                    IconButton(
                                      tooltip: 'Decrease ${line.name}',
                                      onPressed: busy || line.quantity == 1
                                          ? null
                                          : () => run(
                                              () => repository.change(
                                                cart,
                                                line,
                                                line.quantity - 1,
                                              ),
                                            ),
                                      icon: const Icon(Icons.remove),
                                    ),
                                    IconButton(
                                      tooltip: 'Increase ${line.name}',
                                      onPressed: busy || line.quantity == 20
                                          ? null
                                          : () => run(
                                              () => repository.change(
                                                cart,
                                                line,
                                                line.quantity + 1,
                                              ),
                                            ),
                                      icon: const Icon(Icons.add),
                                    ),
                                    IconButton(
                                      tooltip: 'Remove ${line.name}',
                                      onPressed: busy
                                          ? null
                                          : () => run(
                                              () => repository.change(
                                                cart,
                                                line,
                                                0,
                                              ),
                                            ),
                                      icon: const Icon(Icons.delete_outline),
                                    ),
                                  ],
                                ),
                              const Divider(),
                            ],
                            Text(
                              'Total · ${formatPrice(cart.total)}',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Gap.m),
                      if (locked)
                        const Text(
                          'A checkout is pending confirmation. Retry to recover the same order.',
                        ),
                      if (widget.checkout) ...[
                        const FieldLabel('Pickup time'),
                        DropdownButtonFormField<int>(
                          key: ValueKey(locked),
                          initialValue: cart.pickupDelay ?? pickupDelay,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(
                              value: 0,
                              child: Text('As soon as possible'),
                            ),
                            DropdownMenuItem(
                              value: 15,
                              child: Text(
                                '15 minutes later',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 30,
                              child: Text(
                                '30 minutes later',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          onChanged: locked || busy
                              ? null
                              : (value) => setState(() => pickupDelay = value!),
                        ),
                        const SizedBox(height: Gap.m),
                        const Text('Pay at pickup'),
                        const SizedBox(height: Gap.m),
                        if (review)
                          OutlinedButton(
                            onPressed: busy
                                ? null
                                : () => run(() async {
                                    final removed = await repository
                                        .refreshPrices(cart);
                                    if (mounted) {
                                      setState(() {
                                        review = false;
                                        notice = removed == 0
                                            ? 'Prices updated. Review the total.'
                                            : 'Prices updated. $removed unavailable cart lines were removed.';
                                      });
                                    }
                                  }),
                            child: const Text(
                              'Review current prices and availability',
                            ),
                          ),
                        FilledButton(
                          onPressed: busy || review
                              ? null
                              : () => run(() async {
                                  final id = await repository.place(
                                    cart,
                                    pickupDelay,
                                  );
                                  if (context.mounted) {
                                    context.goNamed(
                                      AppRoute.confirmation.name,
                                      pathParameters: {'orderId': id},
                                    );
                                  }
                                }),
                          child: Text(
                            locked ? 'Retry checkout' : 'Place order',
                          ),
                        ),
                      ] else
                        FilledButton(
                          onPressed: busy
                              ? null
                              : () => context.pushNamed(AppRoute.checkout.name),
                          child: Text(
                            locked ? 'Resume checkout' : 'Continue to checkout',
                          ),
                        ),
                    ],
                  );
                },
              ),
        ],
      ),
    );
  }
}

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key, this.hutId});
  final String? hutId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = SessionScope.of(context);
    final access = ref.watch(accessProvider).asData?.value;
    final staff = hutId != null;
    final allowed = !staff || access?.canEdit(hutId!) == true;
    final scope = (
      field: staff ? 'cafeId' : 'ownerUid',
      id: hutId ?? session.uid,
    );
    final hut = staff ? ref.watch(cafeProvider(hutId!)).asData?.value : null;
    return Scaffold(
      appBar: AppBar(title: Text(staff ? 'Hut orders' : 'My orders')),
      body: ScreenBody(
        children: [
          if (allowed && hut != null)
            ListTile(
              title: Text(hut.name),
              subtitle: Text(
                hut.open ? 'Open for pickup' : 'Closed for new orders',
              ),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => context.pushNamed(
                AppRoute.editCafe.name,
                pathParameters: {'cafeId': hut.id},
              ),
            ),
          if (!allowed)
            const Text('This hut queue is unavailable.')
          else
            ref
                .watch(orderListProvider(scope))
                .when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Loading orders',
                    ),
                  ),
                  error: (_, _) => TextButton(
                    onPressed: () => ref.invalidate(orderListProvider(scope)),
                    child: const Text('Retry orders'),
                  ),
                  data: (orders) {
                    final sorted = staff
                        ? [
                            ...orders.where(
                              (o) => o.status != OrderStatus.collected,
                            ),
                            ...orders.where(
                              (o) => o.status == OrderStatus.collected,
                            ),
                          ]
                        : orders;
                    return Column(
                      children: [
                        if (orders.isEmpty)
                          Panel(
                            child: Text(
                              staff
                                  ? 'No orders for this hut yet.'
                                  : 'You have no orders yet.',
                            ),
                          ),
                        for (final order in sorted)
                          ListTile(
                            title: Text(
                              staff
                                  ? '${order.lines.fold(0, (total, line) => total + line.quantity)} items · ${formatPrice(order.total)}'
                                  : order.cafeName,
                            ),
                            subtitle: Text(_date(context, order.pickupAt)),
                            trailing: Tag(order.status.label),
                            onTap: () => context.pushNamed(
                              AppRoute.order.name,
                              pathParameters: {'orderId': order.id},
                            ),
                          ),
                      ],
                    );
                  },
                ),
        ],
      ),
    );
  }
}

class OrderScreen extends ConsumerStatefulWidget {
  const OrderScreen(this.orderId, {super.key, this.confirmation = false});
  final String orderId;
  final bool confirmation;

  @override
  ConsumerState<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends ConsumerState<OrderScreen> {
  bool busy = false;
  String? error;

  Future<void> action(
    String name,
    Map<String, Object?> body, {
    bool display = false,
  }) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data = await ref
          .read(campusApiProvider)
          .request(
            '/v1/orders/${Uri.encodeComponent(widget.orderId)}/$name',
            body: body,
          );
      if (display && mounted) {
        final code = data['code'] as String;
        final expires = DateTime.parse(data['expiresAt'] as String);
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Pickup code'),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Ask the customer to scan or enter this code from their order.',
                ),
                DecoratedBox(
                  decoration: const BoxDecoration(color: Colors.white),
                  child: SizedBox.square(
                    dimension: 192,
                    child: QrImageView(
                      data: 'campus-bites:${widget.orderId}:$code',
                      size: 192,
                      semanticsLabel: 'Order pickup QR code',
                    ),
                  ),
                ),
                SelectableText(
                  code,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text('Expires ${_date(context, expires)}'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () =>
              error = _message(e, 'The order could not be updated. Try again.'),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> enterCode() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _PickupCodeEntry(),
    );
    if (code != null && mounted) {
      await action('collect', {'code': code.toLowerCase()});
    }
  }

  Future<void> scan() async {
    final value = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const PickupScanner()),
    );
    if (!mounted || value == null) return;
    final parts = value.split(':');
    if (parts.length != 3 ||
        parts.first != 'campus-bites' ||
        parts[1] != widget.orderId) {
      setState(
        () => error =
            'This QR code belongs to a different order or is unreadable.',
      );
      return;
    }
    await action('collect', {'code': parts.last});
  }

  @override
  Widget build(BuildContext context) {
    final access = ref.watch(accessProvider).asData?.value;
    final provider = orderProvider(widget.orderId);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.confirmation ? 'Order confirmed' : 'Order status'),
      ),
      body: ScreenBody(
        children: [
          ref
              .watch(provider)
              .when(
                loading: () => const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Loading order',
                  ),
                ),
                error: (_, _) => Column(
                  children: [
                    const Text('This order is unavailable.'),
                    TextButton(
                      onPressed: () => ref.invalidate(provider),
                      child: const Text('Retry order'),
                    ),
                  ],
                ),
                data: (order) {
                  if (order == null) {
                    return const Text('This order is unavailable.');
                  }
                  final staff = access?.canEdit(order.cafeId) == true;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        order.cafeName,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text(order.location),
                      Text('Pickup · ${_date(context, order.pickupAt)}'),
                      const SizedBox(height: Gap.m),
                      Panel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              liveRegion: true,
                              child: Tag(order.status.label),
                            ),
                            for (final step in OrderStatus.values)
                              ListTile(
                                dense: true,
                                leading: Icon(
                                  order.timeline.containsKey(step)
                                      ? Icons.check_circle_outline
                                      : Icons.radio_button_unchecked,
                                ),
                                title: Text(step.label),
                                subtitle: order.timeline[step] == null
                                    ? null
                                    : Text(
                                        _date(context, order.timeline[step]!),
                                      ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Gap.m),
                      Panel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final line in order.lines) ...[
                              Text(
                                '${line.quantity} × ${line.name} · ${line.portion} · ${formatPrice(line.quantity * line.priceMinor)}',
                              ),
                              if (line.notes.isNotEmpty) Text(line.notes),
                            ],
                            const Divider(),
                            Text('Pay at pickup · ${formatPrice(order.total)}'),
                          ],
                        ),
                      ),
                      if (error != null)
                        Semantics(liveRegion: true, child: Text(error!)),
                      const SizedBox(height: Gap.m),
                      if (staff && order.status.staffNext != null)
                        FilledButton(
                          onPressed: busy
                              ? null
                              : () => action('status', {
                                  'status': order.status.staffNext!.name,
                                }),
                          child: Text(
                            'Mark ${order.status.staffNext!.label.toLowerCase()}',
                          ),
                        ),
                      if (order.status == OrderStatus.ready)
                        if (staff)
                          FilledButton(
                            onPressed: busy
                                ? null
                                : () =>
                                      action('pickup-code', {}, display: true),
                            child: const Text('Show pickup QR'),
                          )
                        else if (access != null) ...[
                          FilledButton.icon(
                            onPressed: busy ? null : scan,
                            icon: const Icon(Icons.qr_code_scanner),
                            label: const Text('Scan pickup QR'),
                          ),
                          OutlinedButton(
                            onPressed: busy ? null : enterCode,
                            child: const Text('Enter pickup code'),
                          ),
                        ],
                      if (!staff)
                        TextButton(
                          onPressed: () =>
                              context.goNamed(AppRoute.orders.name),
                          child: const Text('My orders'),
                        ),
                      TextButton(
                        onPressed: () => context.goNamed(AppRoute.home.name),
                        child: const Text('Back to home'),
                      ),
                    ],
                  );
                },
              ),
        ],
      ),
    );
  }
}

class _PickupCodeEntry extends StatefulWidget {
  const _PickupCodeEntry();

  @override
  State<_PickupCodeEntry> createState() => _PickupCodeEntryState();
}

class _PickupCodeEntryState extends State<_PickupCodeEntry> {
  final code = TextEditingController();

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Enter pickup code'),
    content: TextField(
      controller: code,
      autofocus: true,
      autocorrect: false,
      decoration: const InputDecoration(labelText: 'Code shown by hut staff'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, code.text.trim()),
        child: const Text('Confirm pickup'),
      ),
    ],
  );
}

class PickupScanner extends StatefulWidget {
  const PickupScanner({super.key});

  @override
  State<PickupScanner> createState() => _PickupScannerState();
}

class _PickupScannerState extends State<PickupScanner> {
  bool finished = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scan pickup QR')),
    body: Column(
      children: [
        Expanded(
          child: MobileScanner(
            errorBuilder: (_, _) => const Center(
              child: Padding(
                padding: EdgeInsets.all(Gap.l),
                child: Text(
                  'Camera access is unavailable. Return to the order and enter the pickup code.',
                ),
              ),
            ),
            onDetect: (capture) {
              final text = capture.barcodes.firstOrNull?.rawValue;
              if (finished || !mounted || text == null) return;
              finished = true;
              Navigator.pop(context, text);
            },
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back to order'),
        ),
      ],
    ),
  );
}
