import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/features/orders/presentation/orders_screen.dart';
import 'package:apni_dairy/models/catalog_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

final orderDetailProvider = StreamProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) {
      return ref.watch(ordersRepositoryProvider).watchOrderDetail(id);
    });

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({required this.orderId, super.key});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(orderDetailProvider(orderId));
    return Scaffold(
      appBar: AppBar(
        title: Text(context.copy(hi: 'ऑर्डर प्रगति', en: 'Order progress')),
      ),
      body: detail.when(
        loading: () => LoadingState(
          label: context.copy(hi: 'ऑर्डर लोड हो रहा है…', en: 'Loading order…'),
        ),
        error: (_, _) => ErrorState(
          title: context.copy(
            hi: 'ऑर्डर नहीं खुल सका',
            en: 'Order could not open',
          ),
          message: context.copy(
            hi: 'कृपया दोबारा कोशिश करें।',
            en: 'Please try again.',
          ),
          onRetry: () => ref.invalidate(orderDetailProvider(orderId)),
        ),
        data: (order) => ResponsivePage(child: _OrderDetail(order: order)),
      ),
    );
  }
}

class _OrderDetail extends StatelessWidget {
  const _OrderDetail({required this.order});
  final Map<String, dynamic> order;

  @override
  Widget build(BuildContext context) {
    final status = '${order['status']}';
    final id = '${order['id']}';
    final address = order['addresses'] as Map?;
    final items = ((order['order_items'] as List?) ?? const []).cast<Map>();
    final history =
        ((order['order_status_history'] as List?) ?? const [])
            .cast<Map>()
            .toList()
          ..sort(
            (a, b) => '${a['created_at']}'.compareTo('${b['created_at']}'),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.copy(hi: 'मेरा ऑर्डर कहाँ है?', en: 'Where is my order?'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          context.copy(
            hi: 'ऑर्डर #${id.substring(0, 8).toUpperCase()}',
            en: 'Order #${id.substring(0, 8).toUpperCase()}',
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: _ProgressTimeline(status: status, history: history),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _Section(
          title: context.copy(hi: 'डिलीवरी', en: 'Delivery'),
          children: [
            _DetailRow(
              icon: Icons.calendar_today_outlined,
              text:
                  '${order['scheduled_date']} • ${_window(context, '${order['delivery_window']}')}',
            ),
            if (address != null)
              _DetailRow(
                icon: Icons.location_on_outlined,
                text:
                    '${address['house_number'] ?? ''} ${address['street']}, ${address['locality']} – ${address['postal_code'] ?? ''}',
              ),
            _DetailRow(
              icon: Icons.payments_outlined,
              text: _payment(
                context,
                '${order['payment_method']}',
                '${order['payment_status']}',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _Section(
          title: context.copy(hi: 'उत्पाद', en: 'Products'),
          children: [
            ...items.map((item) {
              final product = item['products'] as Map?;
              final name = context.isEnglish
                  ? '${item['product_name_en'] ?? product?['name_en'] ?? ''}'
                  : '${item['product_name_hi'] ?? product?['name_hi'] ?? ''}';
              final packs = item['quantity'] as num? ?? 0;
              final packSize = item['pack_size'] as num?;
              final unit = '${item['unit'] ?? ''}';
              final packLabel = packSize == null
                  ? unit
                  : formatPhysicalQuantity(packSize, unit);
              final totalLabel = packSize == null
                  ? null
                  : formatPhysicalQuantity(packSize * packs, unit);
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(name),
                subtitle: Text(
                  '$packLabel × $packs • ₹${item['unit_price']} ${context.copy(hi: 'प्रति पैक', en: 'per pack')}'
                  '${totalLabel == null ? '' : '\n${context.copy(hi: 'कुल मात्रा', en: 'Total quantity')}: $totalLabel'}',
                ),
                trailing: Text(
                  '₹${item['line_total'] ?? (item['quantity'] as num) * (item['unit_price'] as num)}',
                ),
              );
            }),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                context.copy(hi: 'कुल', en: 'Total'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              trailing: Text(
                '₹${order['total']}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        if (status == 'delivered') ...[
          const SizedBox(height: AppSpacing.md),
          Card(
            color: AppColors.lightGreen,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.copy(
                      hi: 'अपना ऑर्डर जाँचें',
                      en: 'Inspect your order',
                    ),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    context.copy(
                      hi: 'सही उत्पाद और मात्रा, पैकिंग, ताज़गी, टूट-फूट, रिसाव और गायब वस्तुएँ जाँचें।',
                      en: 'Check products and quantities, packaging, freshness, damage, leakage and missing items.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    onPressed: () => context.push('/help?order=$id'),
                    icon: const Icon(Icons.support_agent_outlined),
                    label: Text(
                      context.copy(hi: 'समस्या बताएँ', en: 'Report an issue'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ] else ...[
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: () => context.push('/help?order=$id'),
            icon: const Icon(Icons.support_agent_outlined),
            label: Text(context.copy(hi: 'ऑर्डर सहायता', en: 'Order support')),
          ),
        ],
      ],
    );
  }
}

class _ProgressTimeline extends StatelessWidget {
  const _ProgressTimeline({required this.status, required this.history});
  final String status;
  final List<Map> history;
  static const stages = [
    'received',
    'confirmed',
    'preparing',
    'out_for_delivery',
    'delivered',
  ];

  @override
  Widget build(BuildContext context) {
    if (status == 'cancelled' ||
        status == 'failed' ||
        status == 'failed_delivery') {
      return Text(
        status == 'cancelled'
            ? context.copy(hi: 'ऑर्डर रद्द है', en: 'Order cancelled')
            : context.copy(
                hi: 'डिलीवरी पूरी नहीं हुई',
                en: 'Delivery was not completed',
              ),
      );
    }
    final current = stages.indexOf(status);
    return Column(
      children: [
        for (var i = 0; i < stages.length; i++)
          _TimelineRow(
            label: _stage(context, stages[i]),
            completed: i <= current,
            active: i == current,
            timestamp: _timestamp(stages[i]),
          ),
      ],
    );
  }

  String? _timestamp(String stage) {
    for (final event in history.reversed) {
      if (event['new_status'] == stage) {
        final date = DateTime.tryParse('${event['created_at']}')?.toLocal();
        if (date != null) return DateFormat('d MMM, h:mm a').format(date);
      }
    }
    return null;
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.label,
    required this.completed,
    required this.active,
    this.timestamp,
  });
  final String label;
  final bool completed;
  final bool active;
  final String? timestamp;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Row(
      children: [
        Icon(
          completed ? Icons.check_circle : Icons.radio_button_unchecked,
          color: completed ? AppColors.primaryGreen : AppColors.mutedText,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        if (timestamp != null)
          Text(timestamp!, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          ...children,
        ],
      ),
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, color: AppColors.primaryGreen),
    title: Text(text),
  );
}

String _stage(BuildContext context, String status) => switch (status) {
  'received' => context.copy(hi: 'ऑर्डर मिला', en: 'Order received'),
  'confirmed' => context.copy(hi: 'ऑर्डर कन्फर्म', en: 'Order confirmed'),
  'preparing' => context.copy(
    hi: 'ऑर्डर तैयार हो रहा है',
    en: 'Preparing your order',
  ),
  'out_for_delivery' => context.copy(
    hi: 'डिलीवरी के लिए निकला',
    en: 'Out for delivery',
  ),
  'delivered' => context.copy(hi: 'डिलीवरी पूरी', en: 'Delivered'),
  _ => status,
};

String _window(BuildContext context, String value) => value == 'morning'
    ? context.copy(hi: 'सुबह', en: 'Morning')
    : context.copy(hi: 'शाम', en: 'Evening');

String _payment(BuildContext context, String method, String status) {
  if (method == 'upi') {
    return context.copy(
      hi: 'UPI • मैन्युअल जाँच लंबित',
      en: 'UPI • Manual verification pending',
    );
  }
  return context.copy(hi: 'डिलीवरी पर नकद', en: 'Cash on delivery');
}
