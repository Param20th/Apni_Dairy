import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/mascot/mascot_widget.dart';
import 'package:flutter/material.dart';

class FoundationScreen extends StatelessWidget {
  const FoundationScreen({
    required this.title,
    required this.description,
    super.key,
    this.icon = Icons.local_drink_outlined,
  });
  final String title, description;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: ResponsivePage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MascotWidget(message: description, compact: true),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Column(
              children: [
                Icon(icon, size: 64, color: AppColors.primaryGreen),
                const SizedBox(height: AppSpacing.md),
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'यह स्क्रीन Step 2 और आगे के फीचर के लिए तैयार है।',
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: AppColors.mutedText),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const EmptyState(
            title: 'अभी कोई जानकारी नहीं',
            message: 'Supabase से असली जानकारी मिलने पर यहाँ दिखाई जाएगी।',
          ),
        ],
      ),
    ),
  );
}
