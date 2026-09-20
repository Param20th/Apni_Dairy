import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_bottom_navigation.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/core/widgets/whatsapp_support_button.dart';
import 'package:apni_dairy/features/orders/data/orders_repository.dart';
import 'package:apni_dairy/features/cart/application/cart_controller.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final ordersRepositoryProvider = Provider<OrdersRepository>((ref) {
  return OrdersRepository(ref.watch(supabaseBootstrapProvider).client!);
});

final customerOrdersProvider =
    StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
      return ref.watch(ordersRepositoryProvider).watchCustomerOrders();
    });

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(customerOrdersProvider);
    return Scaffold(
      floatingActionButton: const WhatsAppSupportButton(),
      appBar: AppBar(
        title: Text(context.copy(hi: 'मेरे ऑर्डर', en: 'My orders')),
      ),
      bottomNavigationBar: const AppBottomNavigation(currentIndex: 3),
      body: orders.when(
        loading: () => LoadingState(
          label: context.copy(
            hi: 'ऑर्डर लोड हो रहे हैं…',
            en: 'Loading orders…',
          ),
        ),
        error: (_, _) => ErrorState(
          title: context.copy(
            hi: 'ऑर्डर नहीं खुल सके',
            en: 'Orders could not open',
          ),
          message: context.copy(
            hi: 'इंटरनेट जाँचें और दोबारा कोशिश करें।',
            en: 'Check your connection and try again.',
          ),
          onRetry: () => ref.invalidate(customerOrdersProvider),
        ),
        data: (items) => ResponsivePage(
          child: items.isEmpty
              ? EmptyState(
                  title: context.copy(
                    hi: 'अभी कोई ऑर्डर नहीं है',
                    en: 'No orders yet',
                  ),
                  message: context.copy(
                    hi: 'आपका पहला ऑर्डर करने के बाद उसकी जानकारी यहाँ दिखेगी।',
                    en: 'Your order details will appear here after you place your first order.',
                  ),
                  icon: Icons.receipt_long_outlined,
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) =>
                      _OrderTrackingCard(order: items[index]),
                ),
        ),
      ),
    );
  }
}

class _OrderTrackingCard extends ConsumerStatefulWidget {
  const _OrderTrackingCard({required this.order});

  final Map<String, dynamic> order;

  @override
  ConsumerState<_OrderTrackingCard> createState() => _OrderTrackingCardState();
}

class _OrderTrackingCardState extends ConsumerState<_OrderTrackingCard> {
  bool cancelling = false;
  bool reordering = false;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final id = order['id'].toString();
    final status = order['status'].toString();
    final canCancel = status == 'received' || status == 'confirmed';
    final confirmed = status != 'received' && status != 'cancelled';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.copy(
                      hi: 'ऑर्डर #${id.substring(0, 8).toUpperCase()}',
                      en: 'Order #${id.substring(0, 8).toUpperCase()}',
                    ),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                _StatusChip(status: status),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.copy(
                hi: '₹${order['total']} • डिलीवरी ${order['scheduled_date']}',
                en: '₹${order['total']} • Delivery ${order['scheduled_date']}',
              ),
              style: const TextStyle(color: AppColors.mutedText),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: confirmed ? AppColors.lightGreen : AppColors.milkWhite,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.lightGreen),
              ),
              child: Row(
                children: [
                  Icon(
                    confirmed
                        ? Icons.verified_outlined
                        : Icons.schedule_outlined,
                    color: AppColors.primaryGreen,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      confirmed
                          ? context.copy(
                              hi: 'आपका ऑर्डर कन्फर्म हो गया है',
                              en: 'Your order has been confirmed',
                            )
                          : status == 'cancelled'
                          ? context.copy(
                              hi: 'यह ऑर्डर रद्द हो चुका है',
                              en: 'This order has been cancelled',
                            )
                          : context.copy(
                              hi: 'दुकान से कन्फर्मेशन बाकी है',
                              en: 'Waiting for store confirmation',
                            ),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _TrackingSteps(status: status),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                FilledButton.icon(
                  onPressed: () => context.push('/orders/$id'),
                  icon: const Icon(Icons.route_outlined),
                  label: Text(
                    context.copy(hi: 'ऑर्डर प्रगति', en: 'Order progress'),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: reordering ? null : () => _reorder(context),
                  icon: reordering
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.replay_outlined),
                  label: Text(
                    context.copy(hi: 'फिर से ऑर्डर', en: 'Order again'),
                  ),
                ),
              ],
            ),
            if (canCancel) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: cancelling ? null : () => _cancel(context),
                icon: cancelling
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cancel_outlined),
                label: Text(
                  cancelling
                      ? context.copy(
                          hi: 'रद्द किया जा रहा है…',
                          en: 'Cancelling…',
                        )
                      : context.copy(hi: 'ऑर्डर रद्द करें', en: 'Cancel order'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _reorder(BuildContext context) async {
    setState(() => reordering = true);
    try {
      final result = await ref
          .read(ordersRepositoryProvider)
          .buildReorder('${widget.order['id']}');
      final cart = ref.read(cartProvider.notifier);
      for (final item in result.items) {
        cart.addQuantity(item.product, item.variant, item.quantity);
      }
      if (!context.mounted) return;
      final message = result.items.isEmpty
          ? context.copy(
              hi: 'पिछले ऑर्डर का कोई उत्पाद अभी उपलब्ध नहीं है।',
              en: 'No products from the previous order are currently available.',
            )
          : context.copy(
              hi: '${result.addedCount} वस्तुएँ कार्ट में जोड़ी गईं।${result.unavailable > 0 ? ' उपलब्ध नहीं: ${result.unavailableItems.join(', ')}.' : ''}',
              en: '${result.addedCount} items added to cart.${result.unavailable > 0 ? ' Unavailable: ${result.unavailableItems.join(', ')}.' : ''}',
            );
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      if (result.items.isNotEmpty) context.push('/cart');
    } catch (error) {
      debugPrint('Order again failed: $error');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.copy(
                hi: 'दोबारा ऑर्डर तैयार नहीं हो सका।',
                en: 'Could not prepare the reorder.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => reordering = false);
    }
  }

  Future<void> _cancel(BuildContext context) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          context.copy(hi: 'ऑर्डर रद्द करें?', en: 'Cancel this order?'),
        ),
        content: Text(
          context.copy(
            hi: 'रद्द करने के बाद यह ऑर्डर दोबारा शुरू नहीं किया जा सकेगा।',
            en: 'This order cannot be restarted after cancellation.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.copy(hi: 'वापस जाएँ', en: 'Go back')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.copy(hi: 'हाँ, रद्द करें', en: 'Yes, cancel')),
          ),
        ],
      ),
    );
    if (approved != true || !context.mounted) return;
    setState(() => cancelling = true);
    try {
      await ref
          .read(ordersRepositoryProvider)
          .cancelOrder(widget.order['id'].toString());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.copy(
                hi: 'ऑर्डर रद्द कर दिया गया है।',
                en: 'Order cancelled.',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.copy(
                hi: 'यह ऑर्डर अब रद्द नहीं किया जा सकता। उसकी नई स्थिति जाँचें।',
                en: 'This order can no longer be cancelled. Check its latest status.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => cancelling = false);
    }
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.copy(
        hi: 'ऑर्डर स्थिति: ${_statusLabel(context, status)}',
        en: 'Order status: ${_statusLabel(context, status)}',
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: status == 'cancelled'
              ? Theme.of(context).colorScheme.errorContainer
              : AppColors.lightGreen,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          _statusLabel(context, status),
          style: TextStyle(
            color: status == 'cancelled'
                ? Theme.of(context).colorScheme.onErrorContainer
                : AppColors.primaryGreen,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _TrackingSteps extends StatelessWidget {
  const _TrackingSteps({required this.status});

  final String status;

  static const steps = [
    ('received', 'मिला'),
    ('confirmed', 'कन्फर्म'),
    ('preparing', 'तैयार'),
    ('out_for_delivery', 'रास्ते में'),
    ('delivered', 'पहुंचा'),
  ];

  @override
  Widget build(BuildContext context) {
    if (status == 'cancelled' ||
        status == 'failed_delivery' ||
        status == 'failed') {
      return Text(
        _statusLabel(context, status),
        style: TextStyle(
          color: status == 'cancelled'
              ? Theme.of(context).colorScheme.error
              : AppColors.mutedText,
          fontWeight: FontWeight.w600,
        ),
      );
    }
    final currentIndex = steps.indexWhere((step) => step.$1 == status);
    return Semantics(
      label: context.copy(
        hi: 'ऑर्डर प्रगति: ${_statusLabel(context, status)}',
        en: 'Order progress: ${_statusLabel(context, status)}',
      ),
      child: Row(
        children: [
          for (var index = 0; index < steps.length; index++) ...[
            Expanded(
              child: Column(
                children: [
                  Icon(
                    index <= currentIndex
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 22,
                    color: index <= currentIndex
                        ? AppColors.primaryGreen
                        : AppColors.mutedText,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.isEnglish ? _englishSteps[index] : steps[index].$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            if (index < steps.length - 1)
              Expanded(
                child: Divider(
                  color: index < currentIndex
                      ? AppColors.primaryGreen
                      : AppColors.mutedText,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

const _englishSteps = [
  'Received',
  'Confirmed',
  'Preparing',
  'On the way',
  'Delivered',
];

String _statusLabel(BuildContext context, String status) => switch (status) {
  'received' => context.copy(hi: 'ऑर्डर मिला', en: 'Order received'),
  'confirmed' => context.copy(hi: 'कन्फर्म', en: 'Confirmed'),
  'preparing' => context.copy(hi: 'तैयार हो रहा है', en: 'Preparing'),
  'out_for_delivery' => context.copy(
    hi: 'डिलीवरी के लिए निकला',
    en: 'Out for delivery',
  ),
  'delivered' => context.copy(hi: 'पहुंच गया', en: 'Delivered'),
  'cancelled' => context.copy(hi: 'रद्द', en: 'Cancelled'),
  'failed' || 'failed_delivery' => context.copy(
    hi: 'डिलीवरी नहीं हुई',
    en: 'Delivery failed',
  ),
  _ => status,
};
