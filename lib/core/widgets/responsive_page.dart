import 'package:apni_dairy/core/constants/app_constants.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class ResponsivePage extends StatelessWidget {
  const ResponsivePage({required this.child, super.key, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding:
            padding ??
            EdgeInsets.symmetric(
              horizontal: constraints.maxWidth >= 600
                  ? AppSpacing.xl
                  : AppSpacing.md,
              vertical: AppSpacing.lg,
            ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppConstants.maximumContentWidth,
            ),
            child: child,
          ),
        ),
      ),
    ),
  );
}
