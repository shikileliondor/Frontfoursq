import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/presentation/skeleton.dart';
import '../../../../core/presentation/ui.dart';
import '../../../events/data/event_repository.dart';
import '../../../events/presentation/widgets/event_tiles.dart';
import '../../../membership/presentation/membership_provider.dart';
import '../../../news/data/news_repository.dart';
import '../../../news/presentation/widgets/news_tiles.dart';
import '../../data/church_repository.dart';
import 'church_detail_page.dart';

class MyChurchPage extends ConsumerWidget {
  const MyChurchPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membership = ref.watch(membershipProvider);
    if (membership.churchId != null) {
      final churchId = membership.churchId!;
      Future<void> refresh() async {
        ref.invalidate(churchProvider(churchId));
        ref.invalidate(churchNewsProvider(churchId));
        ref.invalidate(churchEventsProvider(churchId));
        try {
          await Future.wait<Object?>([
            ref.read(churchProvider(churchId).future),
            ref.read(churchNewsProvider(churchId).future),
            ref.read(churchEventsProvider(churchId).future),
          ]);
        } catch (_) {
          // Les providers affichent leur propre erreur ou le cache hors ligne.
        }
      }

      return ChurchDetailPage(
        id: churchId,
        showDirectoryAction: true,
        showTopBar: false,
        onRefresh: refresh,
        footer: _LocalChurchContent(churchId: churchId),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Mon église')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(AppIcons.church, size: 56),
              const SizedBox(height: 16),
              const Text(
                'Choisissez une église pour retrouver ici ses informations.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () =>
                    ref.read(membershipProvider.notifier).restartSetup(),
                child: const Text('Choisir mon église'),
              ),
              TextButton(
                onPressed: () => context.push(AppRoutes.directory),
                child: const Text("Parcourir l'annuaire"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocalChurchContent extends ConsumerWidget {
  const _LocalChurchContent({required this.churchId});

  final String churchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final news = ref.watch(churchNewsProvider(churchId));
    final events = ref.watch(churchEventsProvider(churchId));
    final church = ref.watch(churchProvider(churchId)).asData?.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (church != null &&
            church.isRevappPilot &&
            (church.showPolls || church.showCourses)) ...[
          AppCard(
            child: Column(
              children: withDividers([
                if (church.showPolls)
                  ListTile(
                    leading: const Icon(Icons.poll_outlined),
                    title: const Text('Sondages'),
                    trailing: const Icon(AppIcons.chevronRight),
                    onTap: () => context.push(AppRoutes.polls),
                  ),
                if (church.showCourses)
                  ListTile(
                    leading: const Icon(Icons.menu_book_outlined),
                    title: const Text('Formation biblique'),
                    trailing: const Icon(AppIcons.chevronRight),
                    onTap: () => context.push(AppRoutes.courses),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 28),
        ],
        const SectionHeader('Actualités de mon église'),
        news.when(
          loading: () => const SkeletonRowsCard(count: 2, leadingSize: 58),
          error: (_, _) => _InlineRetry(
            message: 'Impossible de charger les actualités locales.',
            onRetry: () => ref.invalidate(churchNewsProvider(churchId)),
          ),
          data: (articles) => articles.isEmpty
              ? const _InlineEmpty('Aucune actualité locale pour le moment.')
              : AppCard(
                  child: Column(
                    children: withDividers([
                      for (final article in articles.take(3))
                        NewsRow(
                          article: article,
                          onTap: () => context.push(
                            AppRoutes.article(article.id),
                            extra: article,
                          ),
                        ),
                    ]),
                  ),
                ),
        ),
        const SizedBox(height: 28),
        const SectionHeader('Événements de mon église'),
        events.when(
          loading: () => const SkeletonRowsCard(count: 2, leadingSize: 58),
          error: (_, _) => _InlineRetry(
            message: 'Impossible de charger les événements locaux.',
            onRetry: () => ref.invalidate(churchEventsProvider(churchId)),
          ),
          data: (items) {
            final upcoming = upcomingEvents(items).take(3).toList();
            return upcoming.isEmpty
                ? const _InlineEmpty('Aucun événement local à venir.')
                : AppCard(
                    child: Column(
                      children: withDividers([
                        for (final event in upcoming)
                          EventRow(
                            event: event,
                            onTap: () => context.push(
                              AppRoutes.event(event.id),
                              extra: event,
                            ),
                          ),
                      ]),
                    ),
                  );
          },
        ),
      ],
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.muted, height: 1.4),
      ),
    );
  }
}

class _InlineRetry extends StatelessWidget {
  const _InlineRetry({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(AppIcons.retry, size: 18),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}
