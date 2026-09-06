import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/apni_brand_logo.dart';
import 'package:apni_dairy/core/widgets/apni_section_header.dart';
import 'package:apni_dairy/core/widgets/app_bottom_navigation.dart';
import 'package:apni_dairy/core/widgets/product_card.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/core/widgets/whatsapp_support_button.dart';
import 'package:apni_dairy/features/cart/application/cart_controller.dart';
import 'package:apni_dairy/features/home/presentation/widgets/service_identity_banner.dart';
import 'package:apni_dairy/features/home/application/storefront_config_provider.dart';
import 'package:apni_dairy/features/products/application/catalog_providers.dart';
import 'package:apni_dairy/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context)!;
    final config = ref.watch(storefrontConfigProvider).valueOrNull;
    final language = Localizations.localeOf(context).languageCode;
    final announcement = config?.text('announcement_bar', language);
    final offer = config?.offers.isNotEmpty == true
        ? config!.offers.first
        : null;
    return Scaffold(
      floatingActionButton: const WhatsAppSupportButton(),
      bottomNavigationBar: const AppBottomNavigation(currentIndex: 0),
      body: ResponsivePage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HomeHeader(strings: strings),
            const SizedBox(height: AppSpacing.xl),
            if (announcement != null) ...[
              Material(
                color: AppColors.lightGreen,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.campaign_outlined,
                        color: AppColors.primaryGreen,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: Text(announcement)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (offer != null) ...[
              Card(
                color: AppColors.lightGreen,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.local_offer_outlined,
                        color: AppColors.primaryGreen,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${offer[language == 'hi' ? 'title_hi' : 'title_en'] ?? offer['title_hi'] ?? ''}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if ('${offer[language == 'hi' ? 'description_hi' : 'description_en'] ?? ''}'
                                .trim()
                                .isNotEmpty)
                              Text(
                                '${offer[language == 'hi' ? 'description_hi' : 'description_en']}',
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            ServiceIdentityBanner(
              headline: config?.text('homepage_heading', language),
              description: config?.text('service_description', language),
            ),
            const SizedBox(height: AppSpacing.xl),
            const _SearchCard(),
            const SizedBox(height: AppSpacing.xxl),
            ApniSectionHeader(title: strings.dailyLife),
            const SizedBox(height: AppSpacing.sm),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = (constraints.maxWidth - AppSpacing.sm) / 2;
                return Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _RoutineTile(
                      width: width,
                      icon: Icons.event_repeat_rounded,
                      title: strings.dailyMilk,
                      subtitle: strings.dailyMilkSubtitle,
                      status: strings.startDailyMilk,
                      onTap: () => context.push('/recurring-milk'),
                    ),
                    _RoutineTile(
                      width: width,
                      icon: Icons.group_add_outlined,
                      title: strings.guestAction,
                      subtitle: strings.guestSubtitle,
                      special: true,
                      onTap: () => context.push('/mehman'),
                    ),
                    _RoutineTile(
                      width: width,
                      icon: Icons.replay_rounded,
                      title: strings.reorder,
                      subtitle: strings.reorderSubtitle,
                      onTap: () => context.push('/orders'),
                    ),
                    _RoutineTile(
                      width: width,
                      icon: Icons.menu_book_outlined,
                      title: strings.monthlyAccount,
                      subtitle: strings.monthlyAccountSubtitle,
                      onTap: () => context.push('/profile'),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.xxl),
            const _CatalogHomeSections(),
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.strings});
  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const ApniBrandLogo(size: 68, compact: true),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.greeting,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              strings.homeQuestion,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            ActionChip(
              avatar: const Icon(
                Icons.location_on_outlined,
                size: AppSizes.iconSmall,
              ),
              label: Text(strings.addressUnavailable),
              onPressed: () => context.push('/profile'),
            ),
          ],
        ),
      ),
      IconButton(
        onPressed: () => context.push('/profile'),
        tooltip: strings.account,
        icon: const Icon(Icons.account_circle_outlined),
      ),
    ],
  );
}

class _SearchCard extends StatelessWidget {
  const _SearchCard();

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.lightGreen,
    borderRadius: BorderRadius.circular(AppRadius.xl),
    child: InkWell(
      onTap: () => context.push('/products'),
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Row(
          children: [
            const ExcludeSemantics(
              child: CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.primaryGreen,
                child: Icon(
                  Icons.search_rounded,
                  color: Colors.white,
                  size: AppSizes.iconLarge,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'सामान खोजें',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'नाम लिखकर उपलब्ध सामान देखें',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.mutedText),
                  ),
                ],
              ),
            ),
            const ExcludeSemantics(
              child: Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.primaryGreen,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CatalogHomeSections extends ConsumerWidget {
  const _CatalogHomeSections();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context)!;
    final categories = ref.watch(categoriesProvider);
    final products = ref.watch(productsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ApniSectionHeader(
          title: strings.householdGoods,
          actionLabel: strings.seeAll,
          onAction: () => context.push('/categories'),
        ),
        const SizedBox(height: AppSpacing.sm),
        categories.when(
          loading: () => const _HomeSkeleton(height: 92),
          error: (_, _) => _InlineMessage(
            message: 'श्रेणियाँ अभी नहीं खुल सकीं।',
            onRetry: () => ref.invalidate(categoriesProvider),
          ),
          data: (items) => items.isEmpty
              ? const _InlineMessage(
                  message: 'दुकान में श्रेणियाँ जुड़ने पर यहाँ दिखाई देंगी।',
                )
              : Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: items
                      .take(5)
                      .map(
                        (category) => _CategoryTile(
                          label: category.nameHi,
                          onTap: () =>
                              context.push('/products?category=${category.id}'),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        ApniSectionHeader(
          title: 'आज उपलब्ध',
          actionLabel: strings.seeAll,
          onAction: () => context.push('/products'),
        ),
        const SizedBox(height: AppSpacing.sm),
        products.when(
          loading: () => const _HomeSkeleton(height: 280),
          error: (_, _) => _InlineMessage(
            message: 'उपलब्ध सामान अभी नहीं खुल सका।',
            onRetry: () => ref.invalidate(productsProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return const _InlineMessage(
                message: 'आज उपलब्ध सामान दुकान से जुड़ने पर यहाँ दिखाई देगा।',
              );
            }
            final visible = items.take(4).toList();
            return LayoutBuilder(
              builder: (context, constraints) => GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: visible.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: constraints.maxWidth >= 760 ? 4 : 2,
                  crossAxisSpacing: AppSpacing.sm,
                  mainAxisSpacing: AppSpacing.sm,
                  childAspectRatio: .66,
                ),
                itemBuilder: (context, index) {
                  final product = visible[index];
                  final variant = product.firstVariant;
                  return ProductCard(
                    name: product.nameHi,
                    size: variant?.sizeLabel ?? 'माप उपलब्ध नहीं',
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
                                  '${product.nameHi} टोकरी में जोड़ा गया',
                                ),
                              ),
                            );
                          },
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
    child: ActionChip(
      avatar: const Icon(
        Icons.category_outlined,
        color: AppColors.primaryGreen,
      ),
      label: Text(label),
      onPressed: onTap,
      backgroundColor: Colors.white,
      side: const BorderSide(color: AppColors.border),
    ),
  );
}

class _InlineMessage extends StatelessWidget {
  const _InlineMessage({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppRadius.md),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        const ExcludeSemantics(
          child: Icon(Icons.storefront_outlined, color: AppColors.primaryGreen),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(message)),
        if (onRetry != null)
          IconButton(
            onPressed: onRetry,
            tooltip: 'दोबारा कोशिश करें',
            icon: const Icon(Icons.refresh_rounded),
          ),
      ],
    ),
  );
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'जानकारी लोड हो रही है',
    child: Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.lightGreen.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    ),
  );
}

class _RoutineTile extends StatelessWidget {
  const _RoutineTile({
    required this.width,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.status,
    this.special = false,
  });
  final double width;
  final IconData icon;
  final String title;
  final String subtitle;
  final String? status;
  final bool special;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Material(
      color: special ? AppColors.orange : Colors.white,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 184),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    icon,
                    color: AppColors.primaryGreen,
                    size: AppSizes.iconLarge,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: special ? AppColors.darkText : AppColors.mutedText,
                  ),
                ),
                if (status != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    status!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
