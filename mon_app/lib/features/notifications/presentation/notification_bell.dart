import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../data/notification_feed.dart';
import '../../../core/constants/app_icons.dart';

/// Cloche en haut des pages, avec une pastille quand il y a du nouveau.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({this.compact = false, super.key});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsProvider);

    return DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: AppShadows.soft,
      ),
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(),
        child: IconButton(
          constraints: compact
              ? const BoxConstraints.tightFor(width: 40, height: 40)
              : null,
          padding: compact ? EdgeInsets.zero : null,
          iconSize: compact ? 20 : 24,
          tooltip: unread == 0
              ? 'Notifications'
              : '$unread nouvelle${unread > 1 ? 's' : ''} notification${unread > 1 ? 's' : ''}',
          onPressed: () => context.push(AppRoutes.notifications),
          icon: Badge(
            isLabelVisible: unread > 0,
            backgroundColor: AppColors.red,
            label: Text(unread > 9 ? '9+' : '$unread'),
            child: const Icon(
              AppIcons.bell,
              color: AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
