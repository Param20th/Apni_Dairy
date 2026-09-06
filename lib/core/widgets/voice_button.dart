import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

class VoiceButton extends StatelessWidget {
  const VoiceButton({
    required this.onPressed,
    super.key,
    this.label = 'बोलकर ऑर्डर करें',
  });
  final VoidCallback? onPressed;
  final String label;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: ElevatedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.mic_rounded),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        backgroundColor: AppColors.primaryGreen,
      ),
    ),
  );
}
