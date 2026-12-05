import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/app_shell.dart';
import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/formatting/formatters.dart';
import '../../core/network/paged.dart';
import '../../core/presentation/html_content.dart';
import '../../core/presentation/refreshable_scroll_view.dart';
import '../../core/presentation/skeleton.dart';
import '../../core/presentation/social_icons.dart';
import '../../core/presentation/ui.dart';
import '../devotional_library/devotional_favorites.dart';
import 'daily_verse.dart';

/// Carte « Verset du jour » de l'accueil.
class DailyVerseCard extends StatelessWidget {
  const DailyVerseCard({required this.verse, super.key});

  final DailyVerse verse;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.xl);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.lifted,
        gradient: const LinearGradient(
          colors: [AppColors.red, AppColors.redDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(LucideIcons.bookOpen, color: Colors.white70, size: 18),
                SizedBox(width: 8),
                Text(
                  'Verset du jour',
                  style: TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SelectableText(
                '« ${verse.text} »',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              [verse.reference, ?verse.bibleVersion].join(' · '),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                TextButton(
                  onPressed: () => context.push(AppRoutes.verses),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.zero,
                  ),
                  child: const Text('Versets précédents'),
                ),
                const Spacer(),
                VerseShareButtons(verse: verse, color: Colors.white),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class VerseShareButtons extends StatelessWidget {
  const VerseShareButtons({
    required this.verse,
    this.color = AppColors.muted,
    super.key,
  });

  final DailyVerse verse;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Partager sur WhatsApp',
          color: color,
          icon: FaIcon(SocialNetwork.whatsapp.icon),
          onPressed: () => shareOnWhatsApp(verse.shareText),
        ),
        IconButton(
          tooltip: 'Partager le verset',
          color: color,
          icon: const Icon(LucideIcons.share2),
          onPressed: () => shareText(verse.shareText),
        ),
      ],
    );
  }
}

/// Historique des versets (`/verses`).
class VersesPage extends ConsumerStatefulWidget {
  const VersesPage({super.key});

  @override
  ConsumerState<VersesPage> createState() => _VersesPageState();
}

class _VersesPageState extends ConsumerState<VersesPage> {
  String _query = '';
  bool _favoritesOnly = false;

  @override
  Widget build(BuildContext context) {
    final verses = ref.watch(versesProvider);
    final favorites = ref.watch(devotionalFavoritesProvider);
    final visibleVerses = verses.whenData((page) {
      final query = normalizeForSearch(_query);
      return PagedList(
        items: page.items.where((verse) {
          final matchesSearch =
              query.isEmpty ||
              normalizeForSearch(
                '${verse.reference} ${verse.text} ${verse.bibleVersion ?? ''}',
              ).contains(query);
          final matchesFavorite =
              !_favoritesOnly || favorites.contains(verseFavoriteKey(verse.id));
          return matchesSearch && matchesFavorite;
        }).toList(),
        page: page.page,
        lastPage: page.lastPage,
      );
    });
    return Scaffold(
      bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 0),
      body: RefreshableScrollView(
        onRefresh: () => ref.refresh(versesProvider.future),
        slivers: [
          const SliverToBoxAdapter(
            child: DetailTopBar(title: 'Bibliothèque spirituelle'),
          ),
          SliverToBoxAdapter(
            child: DevotionalLibraryControls(
              selectedIndex: 0,
              favoritesOnly: _favoritesOnly,
              searchHint: 'Rechercher un verset',
              onSearchChanged: (value) => setState(() => _query = value),
              onFavoritesChanged: (value) =>
                  setState(() => _favoritesOnly = value),
            ),
          ),
          ...pagedSlivers(
            value: visibleVerses,
            onRetry: () => ref.invalidate(versesProvider),
            onLoadMore: () => ref.read(versesProvider.notifier).loadMore(),
            emptyMessage: _query.isNotEmpty || _favoritesOnly
                ? 'Aucun verset ne correspond à votre recherche'
                : 'Aucun verset publié pour le moment',
            itemBuilder: (verse) => AppCard(
              padding: const EdgeInsets.fromLTRB(16, 14, 4, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (verse.publicationDate != null)
                    Text(
                      FrenchDates.date(verse.publicationDate!),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.subtle,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: SelectableText(
                      '« ${verse.text} »',
                      style: const TextStyle(fontSize: 15, height: 1.5),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          [verse.reference, ?verse.bibleVersion].join(' · '),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        tooltip: favorites.contains(verseFavoriteKey(verse.id))
                            ? 'Retirer des favoris'
                            : 'Ajouter aux favoris',
                        onPressed: () => ref
                            .read(devotionalFavoritesProvider.notifier)
                            .toggle(verseFavoriteKey(verse.id)),
                        icon: Icon(
                          favorites.contains(verseFavoriteKey(verse.id))
                              ? LucideIcons.heart
                              : LucideIcons.heartPlus,
                          color: favorites.contains(verseFavoriteKey(verse.id))
                              ? AppColors.red
                              : AppColors.muted,
                        ),
                      ),
                      VerseShareButtons(verse: verse),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DevotionalLibraryControls extends StatelessWidget {
  const DevotionalLibraryControls({
    required this.selectedIndex,
    required this.favoritesOnly,
    required this.searchHint,
    required this.onSearchChanged,
    required this.onFavoritesChanged,
    super.key,
  });

  final int selectedIndex;
  final bool favoritesOnly;
  final String searchHint;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<bool> onFavoritesChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                value: 0,
                icon: Icon(LucideIcons.bookOpen),
                label: Text('Versets'),
              ),
              ButtonSegment(
                value: 1,
                icon: Icon(LucideIcons.sunrise),
                label: Text('Méditations'),
              ),
            ],
            selected: {selectedIndex},
            onSelectionChanged: (selection) {
              final index = selection.first;
              if (index == selectedIndex) return;
              context.pushReplacement(
                index == 0 ? AppRoutes.verses : AppRoutes.meditations,
              );
            },
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: searchHint,
              prefixIcon: const Icon(LucideIcons.search),
              suffixIcon: IconButton(
                tooltip: favoritesOnly
                    ? 'Afficher tous les contenus'
                    : 'Afficher les favoris',
                onPressed: () => onFavoritesChanged(!favoritesOnly),
                icon: Icon(
                  LucideIcons.heart,
                  color: favoritesOnly ? AppColors.red : AppColors.muted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Slivers d'une liste paginee : squelettes, erreur, vide, cartes, « Charger plus ».
List<Widget> pagedSlivers<T>({
  required AsyncValue<PagedList<T>> value,
  required VoidCallback onRetry,
  required VoidCallback onLoadMore,
  required String emptyMessage,
  required Widget Function(T item) itemBuilder,
}) {
  return value.when(
    loading: () => const [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 32),
        sliver: SliverToBoxAdapter(
          child: SkeletonRowsCard(count: 5, leadingSize: 44),
        ),
      ),
    ],
    error: (error, _) => [
      SliverFillRemaining(
        hasScrollBody: false,
        child: ErrorState(error: error, onRetry: onRetry),
      ),
    ],
    data: (page) => page.items.isEmpty
        ? [
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(icon: LucideIcons.inbox, title: emptyMessage),
            ),
          ]
        : [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              sliver: SliverList.separated(
                itemCount: page.items.length + (page.hasMore ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, index) => index == page.items.length
                    ? Center(
                        child: TextButton(
                          onPressed: onLoadMore,
                          child: const Text('Charger plus'),
                        ),
                      )
                    : itemBuilder(page.items[index]),
              ),
            ),
          ],
  );
}
