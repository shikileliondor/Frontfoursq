import '../core/config/app_edition.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/offline_status.dart';
import '../core/presentation/offline_banner.dart';
import 'router.dart';
import 'theme/app_theme.dart';
import '../features/membership/presentation/membership_provider.dart';
import '../features/notifications/application/notification_membership_sync.dart';

class FoursquareApp extends ConsumerWidget {
  const FoursquareApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(membershipProvider.select((value) => value.churchId), (
      previous,
      next,
    ) {
      if (previous != next) unawaited(syncNotificationMembership(next));
    });
    final router = ref.watch(appRouterProvider);
    final offlineStatus = ref.watch(offlineStatusProvider);

    return MaterialApp.router(
      title: AppEdition.fullName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      builder: (context, child) => Column(
        children: [
          OfflineBanner(status: offlineStatus),
          Expanded(
            child: offlineStatus.isOffline
                ? MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: child ?? const SizedBox.shrink(),
                  )
                : child ?? const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
