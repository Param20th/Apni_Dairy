import 'package:flutter/material.dart';

class ApniBrandLogo extends StatelessWidget {
  const ApniBrandLogo({super.key, this.size = 240, this.compact = false});

  static const assetPath = 'assets/branding/apni_dukaan_logo.png';

  final double size;
  final bool compact;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Apni Dukaan — Aapke Ghar Ki Apni Dukaan',
    child: SizedBox.square(
      dimension: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(compact ? 12 : 24),
        child: Image.asset(
          assetPath,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          cacheWidth: compact ? 192 : 640,
          errorBuilder: (context, error, stackTrace) => const ColoredBox(
            color: Color(0xFFFFFDF7),
            child: Center(
              child: Icon(
                Icons.storefront_rounded,
                color: Color(0xFF1F7A4D),
                size: 48,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
