import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../core/presentation/cover_image.dart';
import '../../core/presentation/external_actions.dart';
import '../../core/presentation/html_content.dart';
import '../../core/presentation/refreshable_scroll_view.dart';
import '../../core/presentation/skeleton.dart';
import '../../core/presentation/ui.dart';
import '../home/data/home_repository.dart';
import 'discover.dart';

IconData discoverIcon(String key) => switch (key) {
  'history' => LucideIcons.history,
  'vision-missions' => LucideIcons.target,
  'doctrine' => LucideIcons.bookOpen,
  'national-office' => LucideIcons.users,
  'organization' => LucideIcons.network,
  'districts-churches' => LucideIcons.mapPin,
  _ => LucideIcons.compass,
};

/// Entree « Découvrir Foursquare » de l'accueil.
class DiscoverTile extends StatelessWidget {
  const DiscoverTile({super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push(AppRoutes.discover),
      padding: const EdgeInsets.all(16),
      child: const Row(
        children: [
          SoftIcon(
            LucideIcons.compass,
            color: AppColors.blue,
            background: AppColors.blueSoft,
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Découvrir Foursquare',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 2),
                Text(
                  'Histoire, vision, doctrine, organisation',
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight, color: AppColors.subtle),
        ],
      ),
    );
  }
}

class DiscoverPage extends ConsumerWidget {
  const DiscoverPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(discoverSectionsProvider);
    return Scaffold(
      body: RefreshableScrollView(
        onRefresh: () => ref.refresh(discoverSectionsProvider.future),
        slivers: [
          const SliverToBoxAdapter(
            child: DetailTopBar(title: 'Découvrir Foursquare'),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            sliver: SliverToBoxAdapter(
              child: sections.when(
                loading: () =>
                    const SkeletonRowsCard(count: 6, leadingSize: 44),
                error: (error, _) => ErrorState(
                  error: error,
                  onRetry: () => ref.invalidate(discoverSectionsProvider),
                ),
                data: (items) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (items.isEmpty)
                      const EmptyState(
                        icon: LucideIcons.compass,
                        title: 'Aucune rubrique publiée pour le moment',
                      )
                    else
                      AppCard(
                        child: Column(
                          children: withDividers([
                            for (final s in items)
                              InfoRow(
                                icon: discoverIcon(s.key),
                                label: 'Foursquare Côte d’Ivoire',
                                value: s.title,
                                onTap: () => context.push(
                                  AppRoutes.discoverSection(s.key),
                                ),
                              ),
                          ], indent: 70),
                        ),
                      ),
                    const SizedBox(height: 24),
                    const FollowUsBlock(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DiscoverSectionPage extends ConsumerWidget {
  const DiscoverSectionPage({required this.sectionKey, super.key});

  final String sectionKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final section = ref.watch(discoverSectionProvider(sectionKey));
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: DetailTopBar()),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
            sliver: SliverToBoxAdapter(
              child: section.when(
                loading: () => const SkeletonParagraph(lines: 8),
                error: (error, _) =>
                    error is ApiException && error.statusCode == 404
                    ? const EmptyState(
                        icon: LucideIcons.searchX,
                        title: 'Rubrique introuvable',
                      )
                    : ErrorState(
                        error: error,
                        onRetry: () =>
                            ref.invalidate(discoverSectionProvider(sectionKey)),
                      ),
                data: (s) => _SectionBody(section: s),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionBody extends StatelessWidget {
  const _SectionBody({required this.section});

  final DiscoverSection section;

  @override
  Widget build(BuildContext context) {
    final s = section;
    final empty =
        s.content == null && s.leaders.isEmpty && s.key != 'districts-churches';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (s.imageUrl != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: CoverImage(url: s.imageUrl),
            ),
          ),
          const SizedBox(height: 20),
        ],
        Text(
          s.title,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 16),
        if (s.content != null) HtmlContent(s.content!),
        if (empty)
          const EmptyState(
            icon: LucideIcons.fileText,
            title: 'Contenu bientôt disponible',
          ),
        if (s.leaders.isNotEmpty) ...[
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              children: withDividers([
                for (final leader in s.leaders) LeaderRow(leader: leader),
              ], indent: 82),
            ),
          ),
        ],
        if (s.key == 'districts-churches') ...[
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => context.push(AppRoutes.directory),
            icon: const Icon(LucideIcons.mapPin, size: 18),
            label: const Text("Voir l'annuaire"),
          ),
        ],
        if (s.illustrationUrl != null) ...[
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: CoverImage(url: s.illustrationUrl),
            ),
          ),
        ],
      ],
    );
  }
}

class LeaderRow extends StatelessWidget {
  const LeaderRow({required this.leader, super.key});

  final Leader leader;

  @override
  Widget build(BuildContext context) {
    final photo = leader.photoUrl;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.surfaceMuted,
            foregroundImage: photo == null
                ? null
                : CachedNetworkImageProvider(photo),
            child: const Icon(LucideIcons.user, color: AppColors.muted),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  leader.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (leader.position != null)
                  Text(
                    leader.position!,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                if (leader.description != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    leader.description!,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.body,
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

/// « Nous suivre » : seulement les liens renseignes, rien sinon.
class FollowUsBlock extends ConsumerWidget {
  const FollowUsBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final links = ref.watch(socialLinksProvider);
    if (links.isEmpty) return const SizedBox.shrink();
    Widget button(IconData icon, String label, String url) => QuickAction(
      icon: icon,
      label: label,
      color: AppColors.navy,
      onTap: () => openExternal(context, () => ExternalActions.web(url)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Nous suivre'),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              if (links.facebook != null)
                button(LucideIcons.thumbsUp, 'Facebook', links.facebook!),
              if (links.tiktok != null)
                button(LucideIcons.music2, 'TikTok', links.tiktok!),
              if (links.youtube != null)
                button(LucideIcons.circlePlay, 'YouTube', links.youtube!),
            ],
          ),
        ),
      ],
    );
  }
}
