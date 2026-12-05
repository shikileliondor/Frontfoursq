import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/formatting/formatters.dart';
import '../../../core/presentation/refreshable_scroll_view.dart';
import '../../../core/presentation/skeleton.dart';
import '../../../core/presentation/ui.dart';
import '../data/notification_feed.dart';

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  /// Date de la visite precedente : ce qui est plus recent reste marque
  /// « nouveau » pendant toute cette visite.
  DateTime? _previousVisit;

  @override
  void initState() {
    super.initState();
    _previousVisit = ref.read(notificationsSeenProvider);
    Future.microtask(() {
      ref.invalidate(notificationsProvider);
      ref.read(notificationsSeenProvider.notifier).markSeen();
    });
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationsProvider);

    return Scaffold(
      body: RefreshableScrollView(
        onRefresh: () => ref.refresh(notificationsProvider.future),
        slivers: [
          const SliverToBoxAdapter(child: DetailTopBar(title: 'Notifications')),
          ...notifications.when(
            loading: () => const [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 32),
                sliver: SliverToBoxAdapter(
                  child: SkeletonRowsCard(
                    count: 5,
                    leadingSize: 44,
                    circle: true,
                  ),
                ),
              ),
            ],
            error: (error, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorState(
                  error: error,
                  onRetry: () => ref.invalidate(notificationsProvider),
                ),
              ),
            ],
            data: (items) {
              if (items.isEmpty) {
                return const [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: 'Aucune notification',
                      message: 'Les annonces de votre Église apparaîtront ici.',
                    ),
                  ),
                ];
              }
              return [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  sliver: SliverToBoxAdapter(
                    child: AppCard(
                      child: Column(
                        children: withDividers([
                          for (final item in items)
                            _NotificationTile(
                              notification: item,
                              isNew:
                                  _previousVisit == null ||
                                  (item.sentAt?.isAfter(_previousVisit!) ??
                                      false),
                            ),
                        ], indent: 72),
                      ),
                    ),
                  ),
                ),
              ];
            },
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.isNew});

  final AppNotification notification;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final (icon, color, background) = switch (notification.type) {
      'DAILY_VERSE' => (LucideIcons.bookOpen, AppColors.red, AppColors.redSoft),
      'DAILY_MEDITATION' => (
        LucideIcons.sunrise,
        AppColors.goldDark,
        AppColors.goldSoft,
      ),
      'NEWS' => (Icons.article_rounded, AppColors.blue, AppColors.blueSoft),
      'EVENT' => (Icons.event_rounded, AppColors.purple, AppColors.purpleSoft),
      'POLL' => (Icons.poll_outlined, AppColors.green, AppColors.greenSoft),
      'ALERT' => (
        Icons.priority_high_rounded,
        AppColors.red,
        AppColors.redSoft,
      ),
      _ => (Icons.campaign_rounded, AppColors.goldDark, AppColors.goldSoft),
    };
    final target = notification.type == 'DAILY_VERSE'
        ? AppRoutes.verses
        : notification.type == 'DAILY_MEDITATION'
        ? (notification.meditationId == null
              ? AppRoutes.meditations
              : AppRoutes.meditation(notification.meditationId!))
        : notification.type == 'POLL'
        ? (notification.pollId == null
              ? AppRoutes.polls
              : AppRoutes.poll(notification.pollId!))
        : notification.newsId != null
        ? AppRoutes.article(notification.newsId!)
        : notification.eventId != null
        ? AppRoutes.event(notification.eventId!)
        : null;
    final sentAt = notification.sentAt;

    return InkWell(
      onTap: target == null ? null : () => context.push(target),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SoftIcon(icon, color: color, background: background),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (isNew)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: 8),
                          decoration: const BoxDecoration(
                            color: AppColors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  if (notification.body != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      notification.body!,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.body,
                        height: 1.45,
                      ),
                    ),
                  ],
                  if (sentAt != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      FrenchDates.ago(sentAt),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.subtle,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (target != null)
              const Padding(
                padding: EdgeInsets.only(left: 4, top: 10),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.subtle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
