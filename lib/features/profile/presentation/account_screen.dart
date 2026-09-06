import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/localization/locale_controller.dart';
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
      appBar: AppBar(title: const Text('Account')),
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
              user?.email ?? 'Guest customer',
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
                      DropdownMenuItem(value: 'pa', child: Text('ਪੰਜਾਬੀ')),
                      DropdownMenuItem(value: 'ur', child: Text('اردو')),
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
                title: const Text('मेरे पते'),
                subtitle: const Text(
                  'Add, edit, delete and choose a default address',
                ),
                onTap: () => context.push('/addresses'),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: () async {
                await ref.read(authRepositoryProvider)!.signOut();
                if (context.mounted) context.go('/login');
              },
              icon: const Icon(Icons.logout),
              label: const Text('लॉग आउट करें'),
            ),
          ],
        ),
      ),
    );
  }
}
