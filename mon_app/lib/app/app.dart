import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

    return MaterialApp.router(
      title: "Foursquare Côte d'Ivoire",
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
    );
  }
}
