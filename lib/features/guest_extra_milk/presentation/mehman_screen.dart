// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/features/cart/application/cart_controller.dart';
import 'package:apni_dairy/features/products/application/catalog_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class MehmanScreen extends ConsumerWidget {
  const MehmanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productsProvider);
    final count = ref.watch(cartCountProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('मेहमान आ गए?')),
      body: ResponsivePage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: AppColors.orange.withValues(alpha: 0.12),
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'मेहमान आ गए?',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkText,
                      ),
                    ),
                    SizedBox(height: AppSpacing.xs),
                    Text('Need something extra today?'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            products.when(
              loading: () =>
                  const LoadingState(label: 'Quick products loading…'),
              error: (_, _) => ErrorState(
                title: 'Products unavailable',
                message: 'Please check the connection.',
                onRetry: () => ref.invalidate(productsProvider),
              ),
              data: (items) {
                final available = items
                    .where(
                      (product) =>
                          product.available && product.firstVariant != null,
                    )
                    .take(8)
                    .toList();
                if (available.isEmpty)
                  return const EmptyState(
                    title: 'अभी कोई उत्पाद उपलब्ध नहीं है।',
                    message: 'Available products will appear here.',
                    icon: Icons.local_drink_outlined,
                  );
                return Column(
                  children: available.map((product) {
                    final variant = product.firstVariant!;
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.lightGreen,
                          child: Icon(
                            Icons.add_shopping_cart,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                        title: Text(product.nameHi),
                        subtitle: Text(
                          '${variant.sizeLabel} • ₹${variant.price}',
                        ),
                        trailing: FilledButton.icon(
                          onPressed: () {
                            ref
                                .read(cartProvider.notifier)
                                .add(product, variant);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${product.nameHi} cart में जोड़ा गया',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.add),
                          label: const Text('Add'),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            if (count > 0) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: () => context.push('/cart'),
                icon: const Icon(Icons.shopping_cart_checkout),
                label: Text('Cart खोलें ($count)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
