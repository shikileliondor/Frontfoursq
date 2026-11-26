import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/presentation/cover_image.dart';
import '../../../../core/presentation/ui.dart';
import '../../domain/models/news_article.dart';

/// Grande carte de la liste des actualites.
class NewsCard extends StatelessWidget {
  const NewsCard({required this.article, required this.onTap, super.key});

  final NewsArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = article.publishedAt;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (article.coverUrl != null)
            AspectRatio(
              aspectRatio: 16 / 10,
              child: CoverImage(url: article.coverUrl),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ScopePill(article.scope),
                    if (date != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        FrenchDates.date(date),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.subtle,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  article.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                    letterSpacing: -0.2,
                  ),
                ),
                if (article.excerpt != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    article.excerpt!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.muted,
                      height: 1.45,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Ligne compacte, pour les listes de l'accueil.
class NewsRow extends StatelessWidget {
  const NewsRow({required this.article, required this.onTap, super.key});

  final NewsArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox.square(
                dimension: 64,
                child: CoverImage(
                  url: article.coverUrl,
                  showWhole: false,
                  placeholderIcon: AppIcons.news,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScopePill(article.scope),
                  const SizedBox(height: 6),
                  Text(
                    article.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(AppIcons.chevronRight, color: AppColors.subtle),
          ],
        ),
      ),
    );
  }
}
