import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class ServiceIdentityBanner extends StatelessWidget {
  const ServiceIdentityBanner({this.headline, this.description, super.key});
  final String? headline;
  final String? description;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: context.copy(
      hi: 'अपनी दुकान, अपनों के लिए। ताज़गी, भरोसा, समय पर, अपनापन। रोज़ की ज़रूरतें, आपकी अपनी लोकल दुकान से।',
      en: 'Apni Dukaan, for your family. Freshness, trust, on-time service and local care.',
    ),
    child: Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.primaryGreen,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadows.card,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontal = constraints.maxWidth >= 640;
          final message = _ServiceMessage(
            centered: !horizontal,
            headline: headline,
            description: description,
          );
          const illustration = _ServiceIllustration();
          return Padding(
            padding: EdgeInsets.all(
              horizontal ? AppSpacing.xxl : AppSpacing.xl,
            ),
            child: horizontal
                ? Row(
                    children: [
                      Expanded(flex: 3, child: message),
                      const SizedBox(width: AppSpacing.xxl),
                      const Expanded(flex: 2, child: illustration),
                    ],
                  )
                : Column(
                    children: [
                      message,
                      const SizedBox(height: AppSpacing.xl),
                      illustration,
                    ],
                  ),
          );
        },
      ),
    ),
  );
}

class _ServiceMessage extends StatelessWidget {
  const _ServiceMessage({
    required this.centered,
    this.headline,
    this.description,
  });

  final bool centered;
  final String? headline;
  final String? description;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          headline ??
              context.copy(
                hi: 'अपनी दुकान,\nअपनों के लिए।',
                en: 'Apni Dukaan,\nfor your family.',
              ),
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            _PromiseWord(
              label: context.copy(hi: 'ताज़गी', en: 'Fresh'),
            ),
            _PromiseWord(
              label: context.copy(hi: 'भरोसा', en: 'Trusted'),
            ),
            _PromiseWord(
              label: context.copy(hi: 'समय पर', en: 'On time'),
            ),
            _PromiseWord(
              label: context.copy(hi: 'अपनापन', en: 'Local care'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          description ??
              context.copy(
                hi: 'रोज़ की ज़रूरतें, आपकी अपनी लोकल दुकान से।',
                en: 'Everyday essentials from your own local shop.',
              ),
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Colors.white, height: 1.5),
        ),
      ],
    ),
  );
}

class _PromiseWord extends StatelessWidget {
  const _PromiseWord({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.lightGreen,
      borderRadius: BorderRadius.circular(AppRadius.xl),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.primaryGreen,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _ServiceIllustration extends StatelessWidget {
  const _ServiceIllustration();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Align(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 240),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.milkWhite,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.storefront_rounded,
              size: 48,
              color: AppColors.primaryGreen,
            ),
            SizedBox(width: AppSpacing.md),
            _AccentIcon(icon: Icons.water_drop_rounded),
            SizedBox(width: AppSpacing.xs),
            _AccentIcon(icon: Icons.local_shipping_outlined),
          ],
        ),
      ),
    ),
  );
}

class _AccentIcon extends StatelessWidget {
  const _AccentIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: AppSizes.minTouchTarget,
    height: AppSizes.minTouchTarget,
    decoration: const BoxDecoration(
      color: AppColors.orange,
      shape: BoxShape.circle,
    ),
    child: Icon(icon, color: AppColors.darkText, size: AppSizes.iconMedium),
  );
}
