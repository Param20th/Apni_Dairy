import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/services/supabase/supabase_bootstrap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final productSourcesProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String?>((ref, productId) async {
      var query = ref
          .watch(supabaseBootstrapProvider)
          .client!
          .from('product_sources')
          .select('*,products(name_hi,name_en,image_url)');
      if (productId != null) query = query.eq('product_id', productId);
      final rows = await query.order('updated_at', ascending: false);
      return rows.map((row) => Map<String, dynamic>.from(row)).toList();
    });

class SourceStoryScreen extends ConsumerWidget {
  const SourceStoryScreen({super.key, this.productId});
  final String? productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sources = ref.watch(productSourcesProvider(productId));
    return Scaffold(
      appBar: AppBar(
        title: Text(context.copy(hi: 'उत्पाद का स्रोत', en: 'Product source')),
      ),
      body: sources.when(
        loading: () => LoadingState(
          label: context.copy(
            hi: 'स्रोत जानकारी लोड हो रही है…',
            en: 'Loading source information…',
          ),
        ),
        error: (_, _) => ErrorState(
          title: context.copy(
            hi: 'जानकारी नहीं खुल सकी',
            en: 'Information could not open',
          ),
          message: context.copy(
            hi: 'कृपया दोबारा कोशिश करें।',
            en: 'Please try again.',
          ),
          onRetry: () => ref.invalidate(productSourcesProvider(productId)),
        ),
        data: (items) => ResponsivePage(
          child: items.isEmpty
              ? EmptyState(
                  title: context.copy(
                    hi: 'स्रोत जानकारी अभी जोड़ी नहीं गई है',
                    en: 'Source information has not been added yet',
                  ),
                  message: context.copy(
                    hi: 'सत्यापित जानकारी उपलब्ध होने पर यहाँ दिखाई जाएगी।',
                    en: 'Verified information will appear here when available.',
                  ),
                  icon: Icons.storefront_outlined,
                )
              : Column(
                  children: items
                      .map((item) => _SourceCard(source: item))
                      .toList(),
                ),
        ),
      ),
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({required this.source});
  final Map<String, dynamic> source;
  @override
  Widget build(BuildContext context) {
    final product = source['products'] as Map?;
    final name = context.isEnglish
        ? '${product?['name_en'] ?? ''}'
        : '${product?['name_hi'] ?? ''}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${source['source_name']}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primaryGreen,
              ),
            ),
            if ('${source['source_location'] ?? ''}'.trim().isNotEmpty)
              Text('${source['source_location']}'),
            if ('${source['packing_information'] ?? ''}'.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text('${source['packing_information']}'),
            ],
            if ('${source['quality_check_message'] ?? ''}'
                .trim()
                .isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text('${source['quality_check_message']}'),
            ],
          ],
        ),
      ),
    );
  }
}
