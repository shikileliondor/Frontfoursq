import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../constants/app_icons.dart';

/// Image distante d'une actualite, d'un evenement ou d'une eglise.
///
/// Les visuels sont souvent des affiches pleines de texte : `showWhole` les
/// montre en entier, posees sur un fond flou tire de la meme image, au lieu de
/// les rogner.
class CoverImage extends StatelessWidget {
  const CoverImage({
    required this.url,
    this.showWhole = true,
    this.placeholderIcon = AppIcons.image,
    super.key,
  });

  final String? url;
  final bool showWhole;
  final IconData placeholderIcon;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    if (url == null) return _Placeholder(icon: placeholderIcon);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 400;
        // Decode a la taille affichee : une affiche de 2000 px pese sinon 16 Mo.
        final provider = ResizeImage.resizeIfNeeded(
          (width * MediaQuery.devicePixelRatioOf(context)).round(),
          null,
          CachedNetworkImageProvider(url),
        );

        final image = Image(
          image: provider,
          fit: showWhole ? BoxFit.contain : BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
            if (wasSynchronouslyLoaded) return child;
            return AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 250),
              child: child,
            );
          },
          errorBuilder: (context, error, stackTrace) =>
              _Placeholder(icon: placeholderIcon),
        );

        return ColoredBox(
          color: AppColors.surfaceMuted,
          child: showWhole
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRect(
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                        child: Image(
                          image: provider,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const SizedBox.shrink(),
                        ),
                      ),
                    ),
                    const ColoredBox(color: Color(0x1A000000)),
                    image,
                  ],
                )
              : image,
        );
      },
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceMuted,
      child: Center(child: Icon(icon, size: 32, color: AppColors.subtle)),
    );
  }
}
