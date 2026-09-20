import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/features/monthly_account/data/monthly_account_repository.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

final monthlyAccountRepositoryProvider = Provider<MonthlyAccountRepository>((
  ref,
) {
  return MonthlyAccountRepository(ref.watch(supabaseBootstrapProvider).client!);
});

final monthlyAccountsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
      return ref.watch(monthlyAccountRepositoryProvider).fetchAccounts();
    });

class MonthlyAccountScreen extends ConsumerWidget {
  const MonthlyAccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(monthlyAccountsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.copy(hi: 'मासिक खाता', en: 'Monthly account')),
      ),
      body: accounts.when(
        loading: () => LoadingState(
          label: context.copy(
            hi: 'खाता लोड हो रहा है…',
            en: 'Loading account…',
          ),
        ),
        error: (_, _) => ErrorState(
          title: context.copy(
            hi: 'खाता नहीं खुल सका',
            en: 'Account could not open',
          ),
          message: context.copy(
            hi: 'कृपया दोबारा कोशिश करें।',
            en: 'Please try again.',
          ),
          onRetry: () => ref.invalidate(monthlyAccountsProvider),
        ),
        data: (items) => ResponsivePage(
          child: items.isEmpty
              ? EmptyState(
                  title: context.copy(
                    hi: 'मासिक खाता सक्रिय नहीं है',
                    en: 'Monthly account is not active',
                  ),
                  message: context.copy(
                    hi: 'क्रेडिट खाता शुरू करने के लिए दुकान से संपर्क करें।',
                    en: 'Contact the store to activate a credit account.',
                  ),
                  icon: Icons.menu_book_outlined,
                )
              : Column(
                  children: items
                      .map((account) => _AccountCard(account: account))
                      .toList(),
                ),
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.account});
  final Map<String, dynamic> account;

  @override
  Widget build(BuildContext context) {
    final total = account['total'] as num? ?? 0;
    final paid = account['paid'] as num? ?? 0;
    final entries =
        ((account['monthly_account_entries'] as List?) ?? const [])
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList()
          ..sort(
            (a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'),
          );
    final month = DateTime.tryParse('${account['month']}');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              month == null
                  ? '${account['month']}'
                  : DateFormat('MMMM yyyy').format(month),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.lightGreen,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _Amount(
                      label: context.copy(hi: 'कुल खरीद', en: 'Purchases'),
                      value: total,
                    ),
                  ),
                  Expanded(
                    child: _Amount(
                      label: context.copy(hi: 'भुगतान', en: 'Payments'),
                      value: paid,
                    ),
                  ),
                  Expanded(
                    child: _Amount(
                      label: context.copy(hi: 'बाकी', en: 'Outstanding'),
                      value: total - paid,
                      strong: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (entries.isEmpty)
              Text(
                context.copy(
                  hi: 'अभी कोई लेन-देन दर्ज नहीं है।',
                  en: 'No transactions recorded yet.',
                ),
              )
            else
              ...entries.map(
                (entry) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    entry['entry_type'] == 'payment'
                        ? Icons.south_west
                        : Icons.north_east,
                    color: AppColors.primaryGreen,
                  ),
                  title: Text(_entryLabel(context, entry)),
                  subtitle: Text('${entry['created_at']}'.split('T').first),
                  trailing: Text(
                    '₹${entry['amount']}\n₹${entry['resulting_balance']}',
                    textAlign: TextAlign.end,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount({
    required this.label,
    required this.value,
    this.strong = false,
  });
  final String label;
  final num value;
  final bool strong;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(label, style: Theme.of(context).textTheme.labelMedium),
      const SizedBox(height: 4),
      Text(
        '₹$value',
        style: strong ? Theme.of(context).textTheme.titleMedium : null,
      ),
    ],
  );
}

String _entryLabel(BuildContext context, Map<String, dynamic> entry) {
  final type = '${entry['entry_type']}';
  final order = entry['orders'] as Map?;
  final items = (order?['order_items'] as List? ?? const []);
  final names = items
      .map((raw) {
        final item = raw as Map;
        final product = item['products'] as Map?;
        return context.isEnglish
            ? '${item['product_name_en'] ?? product?['name_en'] ?? ''}'
            : '${item['product_name_hi'] ?? product?['name_hi'] ?? ''}';
      })
      .where((name) => name.trim().isNotEmpty)
      .join(', ');
  if (type == 'purchase' && names.isNotEmpty) return names;
  return switch (type) {
    'purchase' => context.copy(hi: 'खरीद', en: 'Purchase'),
    'payment' => context.copy(hi: 'भुगतान', en: 'Payment'),
    'adjustment' => context.copy(hi: 'समायोजन', en: 'Adjustment'),
    'reversal' => context.copy(hi: 'ऑर्डर रद्द', en: 'Order reversal'),
    'previous_balance' => context.copy(
      hi: 'पिछला बाकी',
      en: 'Previous balance',
    ),
    _ => type,
  };
}
