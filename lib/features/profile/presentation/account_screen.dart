import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/localization/locale_controller.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_bottom_navigation.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/core/widgets/whatsapp_support_button.dart';
import 'package:apni_dairy/features/auth/application/auth_providers.dart';
import 'package:apni_dairy/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authRepositoryProvider)?.currentUser;
    return Scaffold(
      floatingActionButton: const WhatsAppSupportButton(),
      appBar: AppBar(
        title: Text(context.copy(hi: 'मेरा अकाउंट', en: 'My account')),
      ),
      bottomNavigationBar: const AppBottomNavigation(currentIndex: 4),
      body: ResponsivePage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CircleAvatar(
              radius: 42,
              backgroundColor: AppColors.lightGreen,
              child: Icon(
                Icons.person_outline,
                size: 44,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              user?.email ??
                  context.copy(hi: 'अतिथि ग्राहक', en: 'Guest customer'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xl),
            Card(
              child: ListTile(
                minTileHeight: 64,
                leading: const Icon(Icons.translate_rounded),
                title: Text(AppLocalizations.of(context)!.language),
                subtitle: Text(AppLocalizations.of(context)!.languageSubtitle),
                trailing: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: ref.watch(localeControllerProvider).languageCode,
                    onChanged: (value) {
                      if (value != null) {
                        ref
                            .read(localeControllerProvider.notifier)
                            .select(Locale(value));
                      }
                    },
                    items: const [
                      DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
                      DropdownMenuItem(value: 'en', child: Text('English')),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Card(
              child: ListTile(
                minTileHeight: 56,
                leading: const Icon(Icons.location_on_outlined),
                title: Text(context.copy(hi: 'मेरे पते', en: 'My addresses')),
                subtitle: Text(
                  context.copy(
                    hi: 'पता जोड़ें, बदलें, हटाएँ और डिफ़ॉल्ट पता चुनें',
                    en: 'Add, edit, delete and choose a default address',
                  ),
                ),
                onTap: () => context.push('/addresses'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Card(
              child: Column(
                children: [
                  ListTile(
                    minTileHeight: 56,
                    leading: const Icon(Icons.notifications_outlined),
                    title: Text(
                      context.copy(hi: 'सूचनाएँ', en: 'Notifications'),
                    ),
                    onTap: () => context.push('/notifications'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    minTileHeight: 56,
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Text(
                      context.copy(hi: 'मासिक खाता', en: 'Monthly account'),
                    ),
                    onTap: () => context.push('/monthly-account'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    minTileHeight: 56,
                    leading: const Icon(Icons.inventory_2_outlined),
                    title: Text(
                      context.copy(
                        hi: 'बल्क ऑर्डर पूछताछ',
                        en: 'Bulk order enquiry',
                      ),
                    ),
                    onTap: () => context.push('/bulk-order'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    minTileHeight: 56,
                    leading: const Icon(Icons.storefront_outlined),
                    title: Text(
                      context.copy(hi: 'उत्पाद का स्रोत', en: 'Product source'),
                    ),
                    onTap: () => context.push('/source-story'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    minTileHeight: 56,
                    leading: const Icon(Icons.support_agent_outlined),
                    title: Text(
                      context.copy(hi: 'मदद और सहायता', en: 'Help & support'),
                    ),
                    onTap: () => context.push('/help'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: () async {
                await ref.read(authRepositoryProvider)!.signOut();
                if (context.mounted) context.go('/login');
              },
              icon: const Icon(Icons.logout),
              label: Text(context.copy(hi: 'लॉग आउट करें', en: 'Log out')),
            ),
          ],
        ),
      ),
    );
  }
}
