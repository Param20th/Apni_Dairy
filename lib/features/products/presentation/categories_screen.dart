import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/widgets/app_bottom_navigation.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/core/widgets/whatsapp_support_button.dart';
import 'package:apni_dairy/features/products/application/catalog_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    return Scaffold(
      floatingActionButton: const WhatsAppSupportButton(),
      appBar: AppBar(
        title: Text(context.copy(hi: 'श्रेणियाँ', en: 'Categories')),
      ),
      bottomNavigationBar: const AppBottomNavigation(currentIndex: 1),
      body: categories.when(
        loading: () => LoadingState(
          label: context.copy(
            hi: 'श्रेणियाँ लोड हो रही हैं…',
            en: 'Loading categories…',
          ),
        ),
        error: (_, _) => ErrorState(
          title: context.copy(
            hi: 'श्रेणियाँ नहीं खुलीं',
            en: 'Categories could not open',
          ),
          message: context.copy(
            hi: 'इंटरनेट जाँचें और दोबारा कोशिश करें।',
            en: 'Check your connection and try again.',
          ),
          onRetry: () => ref.invalidate(categoriesProvider),
        ),
        data: (items) => ResponsivePage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.copy(hi: 'क्या चाहिए?', en: 'What do you need?'),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                context.copy(
                  hi: 'सामान की श्रेणी चुनें',
                  en: 'Choose a product category',
                ),
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: AppColors.mutedText),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (items.isEmpty)
                EmptyState(
                  title: context.copy(
                    hi: 'अभी कोई श्रेणी नहीं है',
                    en: 'No categories yet',
                  ),
                  message: context.copy(
                    hi: 'दुकान में श्रेणी जुड़ते ही यहाँ दिखाई देगी।',
                    en: 'Categories will appear here when added to the store.',
                  ),
                  icon: Icons.category_outlined,
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) => GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: constraints.maxWidth >= 700 ? 4 : 2,
                      crossAxisSpacing: AppSpacing.md,
                      mainAxisSpacing: AppSpacing.md,
                      childAspectRatio: 1.25,
                    ),
                    itemBuilder: (context, index) {
                      final category = items[index];
                      return Card(
                        color: AppColors.lightGreen,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          onTap: () =>
                              context.push('/products?category=${category.id}'),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.category_outlined,
                                  size: 40,
                                  color: AppColors.primaryGreen,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  category.nameFor(
                                    Localizations.localeOf(context)
                                        .languageCode,
                                  ),
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
