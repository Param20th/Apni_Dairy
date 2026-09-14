import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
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
      appBar: AppBar(
        title: Text(context.copy(hi: 'सामान', en: 'Products')),
      ),
      bottomNavigationBar: const AppBottomNavigation(currentIndex: 1),
      body: products.when(
        loading: () => LoadingState(
          label: context.copy(
            hi: 'सामान लोड हो रहा है…',
            en: 'Loading products…',
          ),
        ),
        error: (_, _) => ErrorState(
          title: context.copy(
            hi: 'सामान नहीं खुला',
            en: 'Products could not open',
          ),
          message: context.copy(
            hi: 'इंटरनेट जाँचें और दोबारा कोशिश करें।',
            en: 'Check your connection and try again.',
          ),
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
                  decoration: InputDecoration(
                    labelText: context.copy(
                      hi: 'सामान ढूँढें',
                      en: 'Search products',
                    ),
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (filtered.isEmpty)
                  EmptyState(
                    title: query.isEmpty
                        ? context.copy(
                            hi: 'अभी कोई सामान नहीं है',
                            en: 'No products yet',
                          )
                        : context.copy(
                            hi: 'कोई सामान नहीं मिला',
                            en: 'No products found',
                          ),
                    message: query.isEmpty
                        ? context.copy(
                            hi: 'दुकान में सामान जुड़ते ही यहाँ दिखाई देगा।',
                            en: 'Products will appear here when added to the store.',
                          )
                        : context.copy(
                            hi: 'दूसरा नाम लिखकर खोजें।',
                            en: 'Try another search term.',
                          ),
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
                        childAspectRatio: .48,
                      ),
                      itemBuilder: (context, index) {
                        final product = filtered[index];
                        return ProductCard(
                          key: ValueKey(product.id),
                          name: product.nameFor(
                            Localizations.localeOf(context).languageCode,
                          ),
                          variants: product.variants,
                          imageUrl: product.imageUrl,
                          onTap: () => context.push('/products/${product.id}'),
                          onAdd: (variant, packCount) {
                            ref
                                .read(cartProvider.notifier)
                                .addQuantity(product, variant, packCount);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  context.copy(
                                    hi: '${product.nameFor('hi')} कार्ट में जोड़ा गया',
                                    en: '${product.nameFor('en')} added to cart',
                                  ),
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
