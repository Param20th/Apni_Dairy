import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class LargeActionCard extends StatelessWidget {
  const LargeActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
    this.isSpecial = false,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final bool isSpecial;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$title. $subtitle',
    child: Material(
      color: isSpecial ? AppColors.orange : AppColors.lightGreen,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Icon(icon, size: 36, color: AppColors.darkText),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.mutedText),
                    ),
                  ],
                ),
              ),
              const ExcludeSemantics(
                child: Icon(Icons.arrow_forward_ios_rounded, size: 20),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
