import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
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
  int _packCount = 1;
  @override
  Widget build(BuildContext context) {
    final product = ref.watch(productProvider(widget.productId));
    return Scaffold(
      floatingActionButton: const WhatsAppSupportButton(),
      appBar: AppBar(
        title: Text(
          context.copy(hi: 'सामान की जानकारी', en: 'Product details'),
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/cart'),
            tooltip: context.copy(hi: 'कार्ट खोलें', en: 'Open cart'),
            icon: const Icon(Icons.shopping_bag_outlined),
          ),
        ],
      ),
      body: product.when(
        loading: () => const LoadingState(),
        error: (_, _) => ErrorState(
          title: context.copy(hi: 'सामान नहीं मिला', en: 'Product not found'),
          message: context.copy(
            hi: 'यह सामान उपलब्ध नहीं है या लोड नहीं हो सका।',
            en: 'This product is unavailable or could not be loaded.',
          ),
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
                  item.nameFor(Localizations.localeOf(context).languageCode),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                if (item.variants.isEmpty)
                  Text(
                    context.copy(
                      hi: 'इस सामान का माप अभी उपलब्ध नहीं है।',
                      en: 'No size is currently available for this product.',
                    ),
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
                            onSelected: (_) => setState(() {
                              _variantId = variant.id;
                              _packCount = 1;
                            }),
                          ),
                        )
                        .toList(),
                  ),
                if (selected != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    selected.available
                        ? context.copy(hi: 'उपलब्ध', en: 'Available')
                        : context.copy(
                            hi: 'अभी उपलब्ध नहीं',
                            en: 'Unavailable',
                          ),
                    style: TextStyle(
                      color: selected.available
                          ? AppColors.primaryGreen
                          : AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (selected.mrp > selected.price)
                    Text(
                      context.copy(
                        hi: 'एमआरपी ₹${selected.mrp} • ₹${selected.price} प्रति पैक${_packCount == 1 ? '' : '\n₹${_money(selected.price)} × $_packCount = ₹${_money(selected.price * _packCount)}'}',
                        en: 'MRP ₹${selected.mrp} • ₹${selected.price} per pack${_packCount == 1 ? '' : '\n₹${_money(selected.price)} × $_packCount = ₹${_money(selected.price * _packCount)}'}',
                      ),
                      style: Theme.of(context).textTheme.titleLarge,
                    )
                  else
                    Text(
                      _packCount == 1
                          ? '₹${_money(selected.price)}'
                          : '₹${_money(selected.price)} × $_packCount = ₹${_money(selected.price * _packCount)}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                ],
                if (item.descriptionFor(
                      Localizations.localeOf(context).languageCode,
                    ) !=
                    null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    context.copy(
                      hi: 'सामान के बारे में',
                      en: 'About this product',
                    ),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    item.descriptionFor(
                      Localizations.localeOf(context).languageCode,
                    )!,
                  ),
                ],
                if (item.freshnessInfo != null && !context.isEnglish) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    context.copy(
                      hi: 'ताज़गी और गुणवत्ता',
                      en: 'Freshness and quality',
                    ),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(item.freshnessInfo!),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text(
                  context.copy(hi: 'कहाँ से आया?', en: 'Where it comes from'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (item.source == null)
                  Text(
                    context.copy(
                      hi: 'स्रोत की जानकारी अभी उपलब्ध नहीं है।',
                      en: 'Source information is currently unavailable.',
                    ),
                  )
                else ...[
                  Text(
                    item.source!.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (item.source!.location != null)
                    Text(item.source!.location!),
                  if (item.source!.qualityMessage != null && !context.isEnglish)
                    Text(item.source!.qualityMessage!),
                ],
                const SizedBox(height: AppSpacing.xl),
                if (selected != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.outlined(
                        onPressed: selected.available && _packCount > 1
                            ? () => setState(() => _packCount--)
                            : null,
                        tooltip: context.copy(
                          hi: 'एक पैक कम करें',
                          en: 'Remove one pack',
                        ),
                        icon: const Icon(Icons.remove),
                      ),
                      Semantics(
                        label: context.copy(
                          hi: 'पैक की संख्या',
                          en: 'Pack count',
                        ),
                        value: '$_packCount',
                        child: SizedBox(
                          width: 56,
                          child: Text(
                            '$_packCount',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ),
                      IconButton.outlined(
                        onPressed: selected.available
                            ? () => setState(() => _packCount++)
                            : null,
                        tooltip: context.copy(
                          hi: 'एक पैक और जोड़ें',
                          en: 'Add one pack',
                        ),
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  Text(
                    context.copy(
                      hi: 'कुल मात्रा: ${selected.totalSizeLabel(_packCount)}',
                      en: 'Total quantity: ${selected.totalSizeLabel(_packCount)}',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.mutedText),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                ElevatedButton.icon(
                  onPressed: selected?.available == true
                      ? () {
                          ref
                              .read(cartProvider.notifier)
                              .addQuantity(item, selected!, _packCount);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                context.copy(
                                  hi: '${item.nameFor('hi')} के $_packCount पैक कार्ट में जोड़े गए',
                                  en: '$_packCount pack(s) of ${item.nameFor('en')} added to cart',
                                ),
                              ),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.add_shopping_cart),
                  label: Text(
                    context.copy(hi: 'कार्ट में डालें', en: 'Add to cart'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static String _money(num value) =>
      value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);
}
