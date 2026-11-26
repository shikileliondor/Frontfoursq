import 'package:flutter/material.dart';

import '../../core/domain/scope.dart';

/// Palette tiree du logo : la croix (rouge), la coupe (bleu), la colombe
/// (jaune) et la couronne (violet). Chaque niveau de l'Eglise en reprend une.
abstract final class AppColors {
  static const red = Color(0xFFE31E2D);
  static const redDark = Color(0xFFB8121F);
  static const redSoft = Color(0xFFFDE8EA);
  static const blue = Color(0xFF2449B8);
  static const blueSoft = Color(0xFFE8EEFC);
  static const navy = Color(0xFF0E1A3D);
  static const goldDark = Color(0xFF9A6B00);
  static const goldSoft = Color(0xFFFFF4D1);
  static const gold = Color(0xFFF2B705);
  static const purple = Color(0xFF7E2A8C);
  static const purpleSoft = Color(0xFFF5E6F7);
  static const green = Color(0xFF1FA855);
  static const greenSoft = Color(0xFFE3F6EA);

  static const ink = Color(0xFF0E1630);
  static const body = Color(0xFF3B4459);
  static const muted = Color(0xFF6B7489);
  static const subtle = Color(0xFF9AA2B4);
  static const border = Color(0xFFECEEF3);
  static const background = Color(0xFFF5F6FA);
  static const surface = Colors.white;
  static const surfaceMuted = Color(0xFFF0F2F6);

  static Color scope(Scope? scope) => switch (scope) {
    Scope.national => red,
    Scope.district => blue,
    Scope.church => purple,
    null => muted,
  };

  static Color scopeSoft(Scope? scope) => switch (scope) {
    Scope.national => redSoft,
    Scope.district => blueSoft,
    Scope.church => purpleSoft,
    null => surfaceMuted,
  };
}

abstract final class AppRadius {
  static const md = 16.0;
  static const lg = 22.0;
  static const xl = 28.0;
}

abstract final class AppShadows {
  static const soft = [
    BoxShadow(color: Color(0x0B0E1630), blurRadius: 22, offset: Offset(0, 6)),
  ];

  static const lifted = [
    BoxShadow(color: Color(0x240E1A3D), blurRadius: 28, offset: Offset(0, 12)),
  ];
}
