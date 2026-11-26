import 'package:flutter/material.dart';

import 'ui.dart';

/// Reflet qui balaie les formes grises pendant un chargement.
///
/// A placer a l'interieur des cartes : il colore tout ce qui est opaque
/// sous lui, une carte blanche deviendrait grise.
class Shimmer extends StatefulWidget {
  const Shimmer({required this.child, super.key});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(-3 + 4 * t, -0.3),
            end: Alignment(-1 + 4 * t, 0.3),
            colors: const [_base, _highlight, _base],
            stops: const [0.35, 0.5, 0.65],
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

const _base = Color(0xFFE9ECF2);
const _highlight = Color(0xFFF8F9FC);

/// Une forme grise : ligne de texte, image, pastille…
class Bone extends StatelessWidget {
  const Bone({this.width, this.height = 14, this.radius = 8, super.key});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: _base,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Quelques lignes de texte en attente.
class SkeletonParagraph extends StatelessWidget {
  const SkeletonParagraph({this.lines = 5, super.key});

  final int lines;

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < lines; i++) ...[
            FractionallySizedBox(
              widthFactor: i == lines - 1 ? 0.6 : 1,
              child: const Bone(height: 13),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

/// Carte a grande image : actualites, evenements, carrousel.
class SkeletonImageCard extends StatelessWidget {
  const SkeletonImageCard({
    this.aspectRatio = 16 / 10,
    this.withDateBadge = false,
    super.key,
  });

  final double aspectRatio;
  final bool withDateBadge;

  @override
  Widget build(BuildContext context) {
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Bone(width: 72, height: 22, radius: 999),
        SizedBox(height: 12),
        Bone(height: 16),
        SizedBox(height: 8),
        Bone(width: 180, height: 16),
        SizedBox(height: 12),
        Bone(width: 140, height: 12),
      ],
    );

    return AppCard(
      child: Shimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(aspectRatio: aspectRatio, child: const Bone(radius: 0)),
            Padding(
              padding: const EdgeInsets.all(16),
              child: withDateBadge
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Bone(width: 56, height: 56, radius: 17),
                        const SizedBox(width: 14),
                        Expanded(child: text),
                      ],
                    )
                  : text,
            ),
          ],
        ),
      ),
    );
  }
}

/// Carte-liste : eglises, notifications, lignes de l'accueil.
class SkeletonRowsCard extends StatelessWidget {
  const SkeletonRowsCard({
    this.count = 4,
    this.leadingSize = 48,
    this.circle = false,
    super.key,
  });

  final int count;
  final double leadingSize;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: withDividers([
          for (var i = 0; i < count; i++)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Shimmer(
                child: Row(
                  children: [
                    Bone(
                      width: leadingSize,
                      height: leadingSize,
                      radius: circle ? leadingSize / 2 : leadingSize * 0.3,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Bone(height: 14),
                          const SizedBox(height: 8),
                          Bone(width: i.isEven ? 140 : 100, height: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ], indent: 16 + leadingSize + 14),
      ),
    );
  }
}

/// Plusieurs cartes empilees, pour remplir une liste en chargement.
class SkeletonList extends StatelessWidget {
  const SkeletonList({required this.item, this.count = 3, super.key});

  final Widget item;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          item,
        ],
      ],
    );
  }
}

/// Squelette d'une section titree : « Prochains événements », etc.
class SkeletonSectionTitle extends StatelessWidget {
  const SkeletonSectionTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 14, top: 4),
      child: Shimmer(child: Bone(width: 170, height: 18)),
    );
  }
}
