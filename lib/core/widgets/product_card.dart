import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    required this.name,
    required this.size,
    required this.price,
    required this.available,
    required this.onTap,
    required this.onAdd,
    super.key,
    this.imageUrl,
  });
  final String name;
  final String size;
  final num price;
  final bool available;
  final String? imageUrl;
  final VoidCallback onTap;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: _ProductImage(imageUrl: imageUrl),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              size,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.mutedText),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '₹${_money(price)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (available)
                  IconButton.filled(
                    onPressed: onAdd,
                    tooltip: '$name cart में डालें',
                    icon: const Icon(Icons.add),
                  )
                else
                  const Text(
                    'अभी नहीं',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  static String _money(num value) =>
      value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);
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
