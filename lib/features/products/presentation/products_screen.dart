import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_bottom_navigation.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/product_card.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/core/widgets/whatsapp_support_button.dart';
import 'package:apni_dairy/features/cart/application/cart_controller.dart';
import 'package:apni_dairy/features/products/application/catalog_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key, this.categoryId});
  final String? categoryId;
  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    return Scaffold(
      floatingActionButton: const WhatsAppSupportButton(),
      appBar: AppBar(title: const Text('सामान')),
      bottomNavigationBar: const AppBottomNavigation(currentIndex: 1),
      body: products.when(
        loading: () => const LoadingState(label: 'सामान लोड हो रहा है…'),
        error: (_, _) => ErrorState(
          title: 'सामान नहीं खुला',
          message: 'इंटरनेट जाँचें और दोबारा कोशिश करें।',
          onRetry: () => ref.invalidate(productsProvider),
        ),
        data: (items) {
          final query = _query.trim().toLowerCase();
          final filtered = items.where((product) {
            final inCategory =
                widget.categoryId == null ||
                product.categoryId == widget.categoryId;
            final matches =
                query.isEmpty ||
                product.nameHi.toLowerCase().contains(query) ||
                (product.nameEn?.toLowerCase().contains(query) ?? false);
            return inCategory && matches;
          }).toList();
          return ResponsivePage(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  onChanged: (value) => setState(() => _query = value),
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    labelText: 'Product ढूँढें',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (filtered.isEmpty)
                  EmptyState(
                    title: query.isEmpty
                        ? 'अभी कोई product नहीं है'
                        : 'कोई product नहीं मिला',
                    message: query.isEmpty
                        ? 'दुकान में सामान जुड़ते ही यहाँ दिखाई देगा।'
                        : 'दूसरा नाम लिखकर खोजें।',
                    icon: Icons.inventory_2_outlined,
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) => GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: constraints.maxWidth >= 850
                            ? 4
                            : constraints.maxWidth >= 560
                            ? 3
                            : 2,
                        crossAxisSpacing: AppSpacing.sm,
                        mainAxisSpacing: AppSpacing.sm,
                        childAspectRatio: .67,
                      ),
                      itemBuilder: (context, index) {
                        final product = filtered[index];
                        final variant = product.firstVariant;
                        return ProductCard(
                          name: product.nameHi,
                          size: variant?.sizeLabel ?? 'Size उपलब्ध नहीं',
                          price: variant?.price ?? 0,
                          available: variant?.available ?? false,
                          imageUrl: product.imageUrl,
                          onTap: () => context.push('/products/${product.id}'),
                          onAdd: variant == null
                              ? null
                              : () {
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
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
