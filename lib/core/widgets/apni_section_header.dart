import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

class ApniSectionHeader extends StatelessWidget {
  const ApniSectionHeader({
    required this.title,
    super.key,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      ),
      if (actionLabel != null)
        TextButton(
          onPressed: onAction,
          child: Text(
            actionLabel!,
            style: const TextStyle(color: AppColors.primaryGreen),
          ),
        ),
    ],
  );
}
