import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/mascot/mascot_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MascotWidget extends ConsumerWidget {
  const MascotWidget({
    super.key,
    this.message = 'मैं आपकी मदद के लिए यहाँ हूँ।',
    this.compact = false,
  });
  final String message;
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mascotControllerProvider);
    return Semantics(
      label: 'दूध मित्र ${state.name}. $message',
      child: Container(
        padding: EdgeInsets.all(compact ? AppSpacing.sm : AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.lightGreen,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: compact ? 24 : 32,
              backgroundColor: AppColors.milkWhite,
              child: Icon(
                Icons.emoji_people_outlined,
                size: compact ? 30 : 40,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
