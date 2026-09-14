import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/core/widgets/whatsapp_support_button.dart';
import 'package:apni_dairy/features/cart/application/cart_controller.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(cartProvider).values.toList();
    final total = ref.watch(cartTotalProvider);
    return Scaffold(
      floatingActionButton: const WhatsAppSupportButton(),
      appBar: AppBar(
        title: Text(context.copy(hi: 'आपका कार्ट', en: 'Your cart')),
      ),
      body: ResponsivePage(
        child: items.isEmpty
            ? EmptyState(
                title: context.copy(
                  hi: 'कार्ट खाली है',
                  en: 'Your cart is empty',
                ),
                message: context.copy(
                  hi: 'अपनी ज़रूरत का सामान चुनकर कार्ट में डालें।',
                  en: 'Choose what you need and add it to your cart.',
                ),
                icon: Icons.shopping_bag_outlined,
                action: ElevatedButton(
                  onPressed: () => context.go('/categories'),
                  child: Text(
                    context.copy(hi: 'सामान देखें', en: 'Browse products'),
                  ),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Row(
                            children: [
                              SizedBox.square(
                                dimension: 72,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.sm,
                                  ),
                                  child: item.product.imageUrl == null
                                      ? const ColoredBox(
                                          color: AppColors.lightGreen,
                                          child: Icon(
                                            Icons.inventory_2_outlined,
                                          ),
                                        )
                                      : CachedNetworkImage(
                                          imageUrl: item.product.imageUrl!,
                                          fit: BoxFit.cover,
                                        ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.product.nameFor(
                                        Localizations.localeOf(context)
                                            .languageCode,
                                      ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    Text(
                                      '${item.variant.sizeLabel} × ${item.quantity}',
                                    ),
                                    Text(
                                      context.copy(
                                        hi: '₹${item.variant.price} प्रति पैक • कुल ${item.variant.totalSizeLabel(item.quantity)}',
                                        en: '₹${item.variant.price} per pack • Total ${item.variant.totalSizeLabel(item.quantity)}',
                                      ),
                                      style: const TextStyle(
                                        color: AppColors.mutedText,
                                      ),
                                    ),
                                    Text(
                                      '₹${item.total}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                children: [
                                  IconButton(
                                    onPressed: () => ref
                                        .read(cartProvider.notifier)
                                        .add(item.product, item.variant),
                                    tooltip: context.copy(
                                      hi: 'एक और जोड़ें',
                                      en: 'Add one more',
                                    ),
                                    icon: const Icon(Icons.add_circle_outline),
                                  ),
                                  Text(
                                    '${item.quantity}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  IconButton(
                                    onPressed: () => ref
                                        .read(cartProvider.notifier)
                                        .decrement(item.variant.id),
                                    tooltip: context.copy(
                                      hi: 'एक कम करें',
                                      en: 'Remove one',
                                    ),
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    color: AppColors.lightGreen,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            context.copy(hi: 'कुल सामान', en: 'Item total'),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '₹$total',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    context.copy(
                      hi: 'डिलीवरी शुल्क और भुगतान विकल्प पता चुनने के बाद स्पष्ट दिखेंगे।',
                      en: 'Delivery fee and payment options will appear after you select an address.',
                    ),
                    style: TextStyle(color: AppColors.mutedText),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ElevatedButton(
                    onPressed: () => context.push('/checkout'),
                    child: Text(
                      context.copy(hi: 'ऑर्डर करें', en: 'Place order'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
