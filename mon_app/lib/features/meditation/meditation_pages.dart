import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/app_shell.dart';
import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/formatting/formatters.dart';
import '../../core/network/api_client.dart';
import '../../core/network/paged.dart';
import '../../core/presentation/cover_image.dart';
import '../../core/presentation/html_content.dart';
import '../../core/presentation/refreshable_scroll_view.dart';
import '../../core/presentation/skeleton.dart';
import '../../core/presentation/ui.dart';
import '../daily_verse/verse_widgets.dart';
import '../devotional_library/devotional_favorites.dart';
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
                  Text.rich(
                    markdownBoldSpan(meditation.excerpt!),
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
class MeditationsPage extends ConsumerStatefulWidget {
  const MeditationsPage({super.key});

  @override
  ConsumerState<MeditationsPage> createState() => _MeditationsPageState();
}

class _MeditationsPageState extends ConsumerState<MeditationsPage> {
  String _query = '';
  bool _favoritesOnly = false;

  @override
  Widget build(BuildContext context) {
    final meditations = ref.watch(meditationsProvider);
    final favorites = ref.watch(devotionalFavoritesProvider);
    final visibleMeditations = meditations.whenData((page) {
      final query = normalizeForSearch(_query);
      return PagedList(
        items: page.items.where((meditation) {
          final matchesSearch =
              query.isEmpty ||
              normalizeForSearch(
                '${meditation.title} ${meditation.byline ?? ''} ${meditation.excerpt ?? ''}',
              ).contains(query);
          final matchesFavorite =
              !_favoritesOnly ||
              favorites.contains(meditationFavoriteKey(meditation.id));
          return matchesSearch && matchesFavorite;
        }).toList(),
        page: page.page,
        lastPage: page.lastPage,
      );
    });
    return Scaffold(
      bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 0),
      body: RefreshableScrollView(
        onRefresh: () => ref.refresh(meditationsProvider.future),
        slivers: [
          const SliverToBoxAdapter(
            child: DetailTopBar(title: 'Bibliothèque spirituelle'),
          ),
          SliverToBoxAdapter(
            child: DevotionalLibraryControls(
              selectedIndex: 1,
              favoritesOnly: _favoritesOnly,
              searchHint: 'Rechercher une méditation',
              onSearchChanged: (value) => setState(() => _query = value),
              onFavoritesChanged: (value) =>
                  setState(() => _favoritesOnly = value),
            ),
          ),
          ...pagedSlivers(
            value: visibleMeditations,
            onRetry: () => ref.invalidate(meditationsProvider),
            onLoadMore: () => ref.read(meditationsProvider.notifier).loadMore(),
            emptyMessage: _query.isNotEmpty || _favoritesOnly
                ? 'Aucune méditation ne correspond à votre recherche'
                : 'Aucune méditation publiée pour le moment',
            itemBuilder: (m) => AppCard(
              onTap: () => context.push(AppRoutes.meditation(m.id)),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: m.publicationDate == null
                            ? const SizedBox.shrink()
                            : Text(
                                FrenchDates.date(m.publicationDate!),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.subtle,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                      IconButton(
                        tooltip: favorites.contains(meditationFavoriteKey(m.id))
                            ? 'Retirer des favoris'
                            : 'Ajouter aux favoris',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => ref
                            .read(devotionalFavoritesProvider.notifier)
                            .toggle(meditationFavoriteKey(m.id)),
                        icon: Icon(
                          favorites.contains(meditationFavoriteKey(m.id))
                              ? LucideIcons.heart
                              : LucideIcons.heartPlus,
                          color: favorites.contains(meditationFavoriteKey(m.id))
                              ? AppColors.red
                              : AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _Title(m.title, size: 16),
                  if (m.byline != null) ...[
                    const SizedBox(height: 4),
                    _Byline(m.byline!),
                  ],
                  if (m.excerpt != null) ...[
                    const SizedBox(height: 6),
                    Text.rich(
                      markdownBoldSpan(m.excerpt!),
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
    final favorites = ref.watch(devotionalFavoritesProvider);
    final favoriteKey = meditationFavoriteKey(id);
    return Scaffold(
      bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 0),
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
                    HtmlContent(m.content!, readingMode: true)
                  else if (m.excerpt != null)
                    HtmlContent(m.excerpt!, readingMode: true),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: () => ref
                            .read(devotionalFavoritesProvider.notifier)
                            .toggle(favoriteKey),
                        icon: Icon(
                          LucideIcons.heart,
                          size: 18,
                          color: favorites.contains(favoriteKey)
                              ? AppColors.red
                              : null,
                        ),
                        label: Text(
                          favorites.contains(favoriteKey)
                              ? 'En favori'
                              : 'Favori',
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => shareText(m.shareText),
                        icon: const Icon(LucideIcons.share2, size: 18),
                        label: const Text('Partager'),
                      ),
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
