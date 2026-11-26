import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/domain/scope.dart';
import '../../../../core/presentation/cover_image.dart';
import '../../domain/models/church.dart';

/// Photo de l'eglise, sinon ses initiales sur l'une des couleurs du logo.
class ChurchAvatar extends StatelessWidget {
  const ChurchAvatar({required this.church, this.size = 48, super.key});

  final Church church;
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.32);
    if (church.imageUrl != null) {
      return ClipRRect(
        borderRadius: radius,
        child: SizedBox.square(
          dimension: size,
          child: CoverImage(url: church.imageUrl, showWhole: false),
        ),
      );
    }

    // Couleur stable : la meme eglise garde toujours la meme.
    final tone =
        Scope.values[church.name.codeUnits.fold(0, (a, b) => a + b) %
            Scope.values.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.scopeSoft(tone),
        borderRadius: radius,
      ),
      child: Text(
        church.initials,
        style: TextStyle(
          color: AppColors.scope(tone),
          fontSize: size * 0.36,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
