import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/models/catalog_models.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class ProductCard extends StatefulWidget {
  const ProductCard({
    required this.name,
    required this.variants,
    required this.onTap,
    required this.onAdd,
    super.key,
    this.imageUrl,
  });
  final String name;
  final List<CatalogVariant> variants;
  final String? imageUrl;
  final VoidCallback onTap;
  final void Function(CatalogVariant variant, int packCount) onAdd;

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  String? _variantId;
  int _packCount = 1;

  CatalogVariant? get _selected {
    if (widget.variants.isEmpty) return null;
    return widget.variants.firstWhere(
      (variant) => variant.id == _variantId,
      orElse: () => widget.variants.firstWhere(
        (variant) => variant.isDefault,
        orElse: () => widget.variants.first,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant ProductCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_variantId != null &&
        !widget.variants.any((variant) => variant.id == _variantId)) {
      _variantId = null;
      _packCount = 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final available = selected?.available == true;
    final total = (selected?.price ?? 0) * _packCount;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: _ProductImage(imageUrl: widget.imageUrl),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            InkWell(
              onTap: widget.onTap,
              child: Text(
                widget.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            if (widget.variants.isEmpty)
              Text(
                context.copy(
                  hi: 'मात्रा उपलब्ध नहीं',
                  en: 'No quantity option',
                ),
                style: const TextStyle(color: AppColors.error),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: widget.variants
                      .map(
                        (variant) => Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.xs),
                          child: ChoiceChip(
                            label: Text(variant.sizeLabel),
                            selected: selected?.id == variant.id,
                            onSelected: (_) => setState(() {
                              _variantId = variant.id;
                              _packCount = 1;
                            }),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _priceLabel(selected?.price ?? 0, _packCount, total),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.outlined(
                  onPressed: available && _packCount > 1
                      ? () => setState(() => _packCount--)
                      : null,
                  tooltip: context.copy(
                    hi: 'एक पैक कम करें',
                    en: 'Remove one pack',
                  ),
                  icon: const Icon(Icons.remove),
                ),
                Semantics(
                  label: context.copy(hi: 'पैक की संख्या', en: 'Pack count'),
                  value: '$_packCount',
                  child: SizedBox(
                    width: 40,
                    child: Text(
                      '$_packCount',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                IconButton.outlined(
                  onPressed: available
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
            if (!available)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  context.copy(hi: 'अभी उपलब्ध नहीं', en: 'Out of Stock'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            FilledButton.icon(
              onPressed: available && selected != null
                  ? () => widget.onAdd(selected, _packCount)
                  : null,
              icon: const Icon(Icons.add_shopping_cart),
              label: Text(
                context.copy(hi: 'कार्ट में जोड़ें', en: 'Add to cart'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _money(num value) =>
      value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);

  static String _priceLabel(num price, int packs, num total) => packs == 1
      ? '₹${_money(price)}'
      : '₹${_money(price)} × $packs = ₹${_money(total)}';
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.imageUrl});
  final String? imageUrl;
  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) return const _Placeholder();
    return CachedNetworkImage(
      imageUrl: imageUrl!,
      fit: BoxFit.cover,
      memCacheWidth: 600,
      placeholder: (_, _) => const ColoredBox(
        color: AppColors.lightGreen,
        child: Center(child: CircularProgressIndicator()),
      ),
      errorWidget: (_, _, _) => const _Placeholder(),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();
  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.lightGreen,
    child: Center(
      child: Icon(
        Icons.inventory_2_outlined,
        size: 52,
        color: AppColors.primaryGreen,
      ),
    ),
  );
}
