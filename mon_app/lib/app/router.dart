import 'package:flutter/material.dart';
import '../core/config/app_edition.dart';
import '../features/meditation/meditation_pages.dart';
import '../features/discover/discover_pages.dart';
import '../features/daily_verse/verse_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/churches/domain/models/church.dart';
import '../features/churches/presentation/pages/church_detail_page.dart';
import '../features/churches/presentation/pages/churches_page.dart';
import '../features/churches/presentation/pages/my_church_page.dart';
import '../features/courses/course_pages.dart';
import '../features/events/domain/models/event.dart';
import '../features/events/presentation/pages/event_detail_page.dart';
import '../features/events/presentation/pages/events_page.dart';
import '../features/events/presentation/pages/annual_calendar_page.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/news/domain/models/news_article.dart';
import '../features/news/presentation/pages/news_detail_page.dart';
import '../features/news/presentation/pages/news_page.dart';
import '../features/membership/data/district_repository.dart';
import '../features/membership/presentation/membership_provider.dart';
import '../features/membership/presentation/setup_pages.dart';
import '../features/notifications/presentation/notifications_page.dart';
import '../features/onboarding/presentation/pages/onboarding_page.dart';
import '../features/onboarding/presentation/providers/onboarding_providers.dart';
import '../features/privacy/presentation/data_request_page.dart';
import '../features/polls/poll_pages.dart';
import '../features/settings/presentation/settings_page.dart';
import 'app_shell.dart';
import 'routes.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  final hasCompletedOnboarding = ref.watch(onboardingControllerProvider);
  final membership = ref.watch(membershipProvider);
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: !hasCompletedOnboarding
        ? AppRoutes.onboarding
        : membership.isConfigured
        ? AppRoutes.home
        : AppRoutes.setupDistrict,
    redirect: (context, state) {
      final isOnboarding = state.matchedLocation == AppRoutes.onboarding;
      final isSetup = state.matchedLocation.startsWith('/setup/');
      if (!hasCompletedOnboarding && !isOnboarding) return AppRoutes.onboarding;
      if (hasCompletedOnboarding && !membership.isConfigured && !isSetup) {
        return AppRoutes.setupDistrict;
      }
      if (hasCompletedOnboarding &&
          membership.isConfigured &&
          (isOnboarding || isSetup)) {
        return AppRoutes.home;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => OnboardingPage(
          onCompleted: () =>
              ref.read(onboardingControllerProvider.notifier).complete(),
        ),
      ),
      GoRoute(
        path: AppRoutes.setupDistrict,
        // Edition pilote : une seule eglise proposee, pas de liste.
        builder: (context, state) => switch (ref.read(lockedChurchProvider)) {
          final church? => PilotChurchSetupPage(church: church),
          null => const DistrictSetupPage(),
        },
      ),
      GoRoute(
        path: AppRoutes.setupChurch,
        builder: (context, state) {
          final district = state.extra;
          if (district is! District) return const DistrictSetupPage();
          return ChurchSetupPage(district: district);
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          for (final (path, page) in [
            (AppRoutes.home, const HomePage()),
            (AppRoutes.news, const NewsPage()),
            (AppRoutes.events, const EventsPage()),
            (AppRoutes.churches, const MyChurchPage()),
          ])
            StatefulShellBranch(
              routes: [GoRoute(path: path, builder: (context, state) => page)],
            ),
        ],
      ),
      // Les pages detail couvrent la barre d'onglets.
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsPage(),
      ),
      GoRoute(
        path: AppRoutes.verses,
        builder: (context, state) => const VersesPage(),
      ),
      GoRoute(
        path: AppRoutes.meditations,
        builder: (context, state) => const MeditationsPage(),
      ),
      GoRoute(
        path: '/meditations/:id',
        builder: (context, state) =>
            MeditationDetailPage(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.discover,
        builder: (context, state) => const DiscoverPage(),
      ),
      GoRoute(
        path: '/discover/:key',
        builder: (context, state) =>
            DiscoverSectionPage(sectionKey: state.pathParameters['key']!),
      ),
      GoRoute(
        path: AppRoutes.directory,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const DirectoryPage(),
      ),
      GoRoute(
        path: AppRoutes.dataRequest,
        builder: (context, state) => const DataRequestPage(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: AppRoutes.annualCalendar,
        builder: (context, state) => const AnnualCalendarPage(),
      ),
      GoRoute(
        path: AppRoutes.polls,
        builder: (context, state) => const PollsPage(),
      ),
      GoRoute(
        path: '${AppRoutes.polls}/:id',
        builder: (context, state) => PollDetailPage(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.courses,
        builder: (context, state) => const CoursesPage(),
      ),
      GoRoute(
        path: '${AppRoutes.courses}/:id',
        builder: (context, state) => CourseDetailPage(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/article/:id',
        builder: (context, state) => NewsDetailPage(
          id: state.pathParameters['id']!,
          initial: state.extra is NewsArticle
              ? state.extra! as NewsArticle
              : null,
        ),
      ),
      GoRoute(
        path: '/event/:id',
        builder: (context, state) => EventDetailPage(
          id: state.pathParameters['id']!,
          initial: state.extra is Event ? state.extra! as Event : null,
        ),
      ),
      GoRoute(
        path: '/church/:id',
        builder: (context, state) => ChurchDetailPage(
          id: state.pathParameters['id']!,
          initial: state.extra is Church ? state.extra! as Church : null,
        ),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
