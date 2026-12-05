import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_edition.dart';
import '../../../../app/app_shell.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/presentation/cover_image.dart';
import '../../../../core/presentation/external_actions.dart';
import '../../../../core/presentation/skeleton.dart';
import '../../../../core/presentation/social_icons.dart';
import '../../../../core/presentation/ui.dart';
import '../../data/news_repository.dart';
import '../../domain/models/news_article.dart';

class NewsDetailPage extends ConsumerWidget {
  const NewsDetailPage({required this.id, this.initial, super.key});

  final String id;

  /// L'article deja affiche dans la liste : la page s'ouvre sans attendre,
  /// le texte complet arrive ensuite.
  final NewsArticle? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(newsArticleProvider(id));
    final article = detail.value ?? initial;
    void retry() => ref.invalidate(newsArticleProvider(id));

    if (article == null) {
      return Scaffold(
        bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 1),
        body: Column(
          children: [
            const DetailTopBar(),
            Expanded(
              child: detail.hasError
                  ? ErrorState(error: detail.error, onRetry: retry)
                  : const LoadingState(),
            ),
          ],
        ),
      );
    }

    final date = article.publishedAt;
    final content = detail.value?.content;

    return Scaffold(
      bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 1),
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: DetailTopBar()),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
            sliver: SliverList.list(
              children: [
                if (article.coverUrl != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: CoverImage(url: article.coverUrl),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ScopePill(article.scope),
                    if (article.sourceLabel != null)
                      Pill(label: article.sourceLabel!),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  article.title,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    height: 1.2,
                  ),
                ),
                if (date != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Publié le ${FrenchDates.date(date)}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: QuickAction.network(
                    SocialNetwork.whatsapp,
                    label: 'Partager sur WhatsApp',
                    onTap: () => openExternal(
                      context,
                      () => ExternalActions.shareToWhatsApp(
                        _newsShareText(article),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (content != null)
                  _Paragraphs(content)
                else ...[
                  if (article.excerpt != null) _Paragraphs(article.excerpt!),
                  const SizedBox(height: 16),
                  if (detail.isLoading)
                    const SkeletonParagraph()
                  else if (detail.hasError)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: retry,
                        icon: const Icon(AppIcons.retry),
                        label: const Text("Charger l'article complet"),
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

String _newsShareText(NewsArticle article) {
  final description = article.excerpt ?? article.content;
  return [
    'Actualité ${AppEdition.name}',
    article.title,
    if (description != null && description.trim().isNotEmpty)
      description.trim(),
  ].join('\n\n');
}

class _Paragraphs extends StatelessWidget {
  const _Paragraphs(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final paragraph in text.split('\n\n'))
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              paragraph,
              style: const TextStyle(
                fontSize: 15.5,
                color: AppColors.body,
                height: 1.65,
              ),
            ),
          ),
      ],
    );
  }
}
