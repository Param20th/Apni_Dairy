import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_bottom_navigation.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/core/widgets/whatsapp_support_button.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final customerOrdersProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      final client = ref.watch(supabaseBootstrapProvider).client!;
      return client
          .from('orders')
          .select(
            'id,scheduled_date,status,total,created_at,order_items(quantity,products(name_hi))',
          )
          .order('created_at', ascending: false);
    });

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(customerOrdersProvider);
    return Scaffold(
      floatingActionButton: const WhatsAppSupportButton(),
      appBar: AppBar(title: const Text('मेरे Orders')),
      bottomNavigationBar: const AppBottomNavigation(currentIndex: 3),
      body: orders.when(
        loading: () => const LoadingState(label: 'Orders लोड हो रहे हैं…'),
        error: (_, _) => ErrorState(
          title: 'Orders नहीं खुले',
          message: 'इंटरनेट जाँचें और दोबारा कोशिश करें।',
          onRetry: () => ref.invalidate(customerOrdersProvider),
        ),
        data: (items) => ResponsivePage(
          child: items.isEmpty
              ? const EmptyState(
                  title: 'अभी कोई order नहीं है',
                  message:
                      'आपका पहला order करने के बाद उसकी जानकारी यहाँ दिखेगी।',
                  icon: Icons.receipt_long_outlined,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: items.map((order) {
                    final id = order['id'] as String;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Order #${id.substring(0, 8).toUpperCase()}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '₹${order['total']}  •  ${_status(order['status'] as String)}',
                              ),
                              Text(
                                '${order['scheduled_date']}',
                                style: const TextStyle(
                                  color: AppColors.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ),
      ),
    );
  }

  static String _status(String status) => switch (status) {
    'received' => 'Order मिल गया',
    'preparing' => 'तैयार हो रहा है',
    'out_for_delivery' => 'Delivery के लिए निकल गया',
    'delivered' => 'पहुँच गया',
    'cancelled' => 'रद्द',
    'failed' => 'पूरा नहीं हुआ',
    _ => status,
  };
}
