import 'package:flutter/material.dart';

abstract final class AppSpacing {
  static const xxs = 4.0,
      xs = 8.0,
      sm = 12.0,
      md = 16.0,
      lg = 20.0,
      xl = 24.0,
      xxl = 32.0,
      xxxl = 40.0;
}

abstract final class AppRadius {
  static const xs = 8.0, sm = 12.0, md = 16.0, lg = 20.0, xl = 24.0;
}

abstract final class AppMotion {
  static const quick = Duration(milliseconds: 180),
      standard = Duration(milliseconds: 240),
      emphasized = Duration(milliseconds: 350);
  static const curve = Curves.easeOutCubic;
}

abstract final class AppSizes {
  static const minTouchTarget = 48.0;
  static const buttonHeight = 56.0;
  static const iconSmall = 20.0;
  static const iconMedium = 24.0;
  static const iconLarge = 32.0;
}

abstract final class AppShadows {
  static const card = <BoxShadow>[
    BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 6)),
  ];
}
