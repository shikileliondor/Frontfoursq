import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/formatting/formatters.dart';
import '../../core/network/api_client.dart';
import '../../core/presentation/cover_image.dart';
import '../../core/presentation/html_content.dart';
import '../../core/presentation/refreshable_scroll_view.dart';
import '../../core/presentation/skeleton.dart';
import '../../core/presentation/ui.dart';
import '../daily_verse/verse_widgets.dart';
import 'meditation.dart';

/// Carte « Méditation du jour » de l'accueil.
class MeditationCard extends StatelessWidget {
  const MeditationCard({required this.meditation, super.key});

  final Meditation meditation;

  @override
  Widget build(BuildContext context) {
    void open() => context.push(AppRoutes.meditation(meditation.id));
    return AppCard(
      onTap: open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (meditation.imageUrl != null)
            AspectRatio(
              aspectRatio: 16 / 9,
              child: CoverImage(url: meditation.imageUrl),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Pill(
                  label: 'Méditation du jour',
                  icon: LucideIcons.sunrise,
                  color: AppColors.goldDark,
                  background: AppColors.goldSoft,
                ),
                const SizedBox(height: 10),
                _Title(meditation.title),
                if (meditation.byline != null) ...[
                  const SizedBox(height: 4),
                  _Byline(meditation.byline!),
                ],
                if (meditation.excerpt != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    meditation.excerpt!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.body, height: 1.5),
                  ),
                ],
                Row(
                  children: [
                    TextButton(
                      onPressed: open,
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      child: const Text('Lire la méditation'),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => context.push(AppRoutes.meditations),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.muted,
                      ),
                      child: const Text('Toutes les méditations'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text, {this.size = 17});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, height: 1.3),
  );
}

class _Byline extends StatelessWidget {
  const _Byline(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: AppColors.muted,
      fontWeight: FontWeight.w600,
      fontSize: 13,
    ),
  );
}

/// Historique (`/meditations`).
class MeditationsPage extends ConsumerWidget {
  const MeditationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: RefreshableScrollView(
        onRefresh: () => ref.refresh(meditationsProvider.future),
        slivers: [
          const SliverToBoxAdapter(child: DetailTopBar(title: 'Méditations')),
          ...pagedSlivers(
            value: ref.watch(meditationsProvider),
            onRetry: () => ref.invalidate(meditationsProvider),
            onLoadMore: () => ref.read(meditationsProvider.notifier).loadMore(),
            emptyMessage: 'Aucune méditation publiée pour le moment',
            itemBuilder: (m) => AppCard(
              onTap: () => context.push(AppRoutes.meditation(m.id)),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (m.publicationDate != null)
                    Text(
                      FrenchDates.date(m.publicationDate!),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.subtle,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  const SizedBox(height: 6),
                  _Title(m.title, size: 16),
                  if (m.byline != null) ...[
                    const SizedBox(height: 4),
                    _Byline(m.byline!),
                  ],
                  if (m.excerpt != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      m.excerpt!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.body),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Detail (`/meditations/:id`).
class MeditationDetailPage extends ConsumerWidget {
  const MeditationDetailPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(meditationProvider(id));
    return Scaffold(
      body: detail.when(
        loading: () => const Column(
          children: [
            DetailTopBar(),
            Padding(
              padding: EdgeInsets.all(20),
              child: SkeletonParagraph(lines: 8),
            ),
          ],
        ),
        error: (error, _) => Column(
          children: [
            const DetailTopBar(),
            Expanded(
              child: error is ApiException && error.statusCode == 404
                  ? const EmptyState(
                      icon: LucideIcons.searchX,
                      title: 'Méditation introuvable',
                    )
                  : ErrorState(
                      error: error,
                      onRetry: () => ref.invalidate(meditationProvider(id)),
                    ),
            ),
          ],
        ),
        data: (m) => CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: DetailTopBar()),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
              sliver: SliverList.list(
                children: [
                  if (m.imageUrl != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      child: AspectRatio(
                        aspectRatio: 4 / 3,
                        child: CoverImage(url: m.imageUrl),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  _Title(m.title, size: 26),
                  const SizedBox(height: 8),
                  if (m.publicationDate != null)
                    _Byline(FrenchDates.date(m.publicationDate!)),
                  if (m.byline != null) _Byline(m.byline!),
                  const SizedBox(height: 20),
                  if (m.content != null)
                    HtmlContent(m.content!)
                  else if (m.excerpt != null)
                    Text(m.excerpt!, style: const TextStyle(height: 1.6)),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => shareText(m.shareText),
                        icon: const Icon(LucideIcons.share2, size: 18),
                        label: const Text('Partager'),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => context.push(AppRoutes.meditations),
                        child: const Text('Toutes les méditations'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
