import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/core/widgets/whatsapp_support_button.dart';
import 'package:apni_dairy/features/cart/application/cart_controller.dart';
import 'package:apni_dairy/features/products/application/catalog_providers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({required this.productId, super.key});
  final String productId;
  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  String? _variantId;
  @override
  Widget build(BuildContext context) {
    final product = ref.watch(productProvider(widget.productId));
    return Scaffold(
      floatingActionButton: const WhatsAppSupportButton(),
      appBar: AppBar(
        title: const Text('Product की जानकारी'),
        actions: [
          IconButton(
            onPressed: () => context.push('/cart'),
            tooltip: 'Cart खोलें',
            icon: const Icon(Icons.shopping_bag_outlined),
          ),
        ],
      ),
      body: product.when(
        loading: () => const LoadingState(),
        error: (_, _) => ErrorState(
          title: 'Product नहीं मिला',
          message: 'यह product उपलब्ध नहीं है या लोड नहीं हो सका।',
          onRetry: () => ref.invalidate(productProvider(widget.productId)),
        ),
        data: (item) {
          final selected =
              item.variants
                  .where((variant) => variant.id == _variantId)
                  .firstOrNull ??
              item.firstVariant;
          return ResponsivePage(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 1.35,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    child: item.imageUrl == null
                        ? const ColoredBox(
                            color: AppColors.lightGreen,
                            child: Icon(
                              Icons.inventory_2_outlined,
                              size: 88,
                              color: AppColors.primaryGreen,
                            ),
                          )
                        : CachedNetworkImage(
                            imageUrl: item.imageUrl!,
                            fit: BoxFit.cover,
                            errorWidget: (_, _, _) => const ColoredBox(
                              color: AppColors.lightGreen,
                              child: Icon(
                                Icons.inventory_2_outlined,
                                size: 88,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  item.nameHi,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (item.nameEn != null)
                  Text(
                    item.nameEn!,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: AppColors.mutedText),
                  ),
                const SizedBox(height: AppSpacing.md),
                if (item.variants.isEmpty)
                  const Text(
                    'इस product का size अभी उपलब्ध नहीं है।',
                    style: TextStyle(color: AppColors.error),
                  )
                else
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: item.variants
                        .map(
                          (variant) => ChoiceChip(
                            label: Text(
                              '${variant.sizeLabel} • ₹${variant.price}',
                            ),
                            selected: selected?.id == variant.id,
                            onSelected: (_) =>
                                setState(() => _variantId = variant.id),
                          ),
                        )
                        .toList(),
                  ),
                if (selected != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    selected.available ? 'उपलब्ध' : 'अभी उपलब्ध नहीं',
                    style: TextStyle(
                      color: selected.available
                          ? AppColors.primaryGreen
                          : AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (selected.mrp > selected.price)
                    Text(
                      'MRP ₹${selected.mrp}  •  आज ₹${selected.price}',
                      style: Theme.of(context).textTheme.titleLarge,
                    )
                  else
                    Text(
                      '₹${selected.price}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                ],
                if (item.descriptionHi != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Product के बारे में',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(item.descriptionHi!),
                ],
                if (item.freshnessInfo != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'ताज़गी और गुणवत्ता',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(item.freshnessInfo!),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'कहाँ से आया?',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (item.source == null)
                  const Text('Source information currently unavailable.')
                else ...[
                  Text(
                    item.source!.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (item.source!.location != null)
                    Text(item.source!.location!),
                  if (item.source!.qualityMessage != null)
                    Text(item.source!.qualityMessage!),
                ],
                const SizedBox(height: AppSpacing.xl),
                ElevatedButton.icon(
                  onPressed: selected?.available == true
                      ? () {
                          ref.read(cartProvider.notifier).add(item, selected!);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${item.nameHi} cart में जोड़ा गया',
                              ),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('Cart में डालें'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
