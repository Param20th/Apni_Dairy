import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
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
      appBar: AppBar(title: const Text('Categories')),
      bottomNavigationBar: const AppBottomNavigation(currentIndex: 1),
      body: categories.when(
        loading: () => const LoadingState(label: 'Categories लोड हो रही हैं…'),
        error: (_, _) => ErrorState(
          title: 'Categories नहीं खुलीं',
          message: 'इंटरनेट जाँचें और दोबारा कोशिश करें।',
          onRetry: () => ref.invalidate(categoriesProvider),
        ),
        data: (items) => ResponsivePage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'क्या चाहिए?',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'सामान की category चुनें',
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: AppColors.mutedText),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (items.isEmpty)
                const EmptyState(
                  title: 'अभी कोई category नहीं है',
                  message: 'दुकान में category जुड़ते ही यहाँ दिखाई देगी।',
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
                                  category.nameHi,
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
