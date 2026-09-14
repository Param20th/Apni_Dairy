import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/widgets/apni_brand_logo.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: ResponsivePage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.xl),
          const Center(child: ApniBrandLogo(size: 260)),
          Text(
            context.copy(
              hi: 'दूध और डेयरी अब घर तक',
              en: 'Milk and dairy, delivered home',
            ),
            style: Theme.of(context).textTheme.displaySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            context.copy(
              hi: 'रोज़ का दूध सेट करें या जब ज़रूरत हो तब मंगाएँ।',
              en: 'Set your daily milk or order whenever you need it.',
            ),
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
          ElevatedButton(
            onPressed: () => context.go('/login'),
            child: Text(context.copy(hi: 'शुरू करें', en: 'Get started')),
          ),
        ],
      ),
    ),
  );
}
