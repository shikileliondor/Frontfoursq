import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/notifications/data/notification_feed.dart';
import '../features/privacy/presentation/consent_sheets.dart';
import 'routes.dart';
import 'theme/app_colors.dart';
import '../core/constants/app_icons.dart';

/// Les quatre onglets. Chacun garde sa position quand on passe a un autre.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  // De retour dans l'app : une notification a pu arriver entre-temps.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(notificationsProvider),
    );
    // Question des notifications, une seule fois, une fois l'app ouverte.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) maybeAskPushConsent(context, ref);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final navigationShell = widget.navigationShell;
    final index = navigationShell.currentIndex;
    void selectBranch(int branch) =>
        navigationShell.goBranch(branch, initialLocation: branch == index);

    return PopScope(
      // Retour depuis un autre onglet : revenir a l'accueil avant de quitter.
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) navigationShell.goBranch(0);
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useRail = constraints.maxWidth >= 720;
          final extendedRail = constraints.maxWidth >= 1100;
          return Scaffold(
            body: useRail
                ? Row(
                    children: [
                      SafeArea(
                        right: false,
                        child: NavigationRail(
                          selectedIndex: index,
                          extended: extendedRail,
                          minExtendedWidth: 210,
                          labelType: extendedRail
                              ? NavigationRailLabelType.none
                              : NavigationRailLabelType.all,
                          onDestinationSelected: selectBranch,
                          leading: const Padding(
                            padding: EdgeInsets.only(bottom: 20),
                            child: Icon(
                              AppIcons.sparkle,
                              color: AppColors.red,
                              size: 30,
                            ),
                          ),
                          destinations: const [
                            NavigationRailDestination(
                              icon: Icon(AppIcons.home),
                              selectedIcon: Icon(AppIcons.homeActive),
                              label: Text('Accueil'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(AppIcons.news),
                              selectedIcon: Icon(AppIcons.newsActive),
                              label: Text('Actualités'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(AppIcons.events),
                              selectedIcon: Icon(AppIcons.eventsActive),
                              label: Text('Événements'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(AppIcons.church),
                              selectedIcon: Icon(AppIcons.churchActive),
                              label: Text('Mon église'),
                            ),
                          ],
                        ),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(child: navigationShell),
                    ],
                  )
                : navigationShell,
            bottomNavigationBar: useRail
                ? null
                : AppBottomNavigationBar(
                    currentIndex: index,
                    onDestinationSelected: selectBranch,
                  ),
          );
        },
      ),
    );
  }
}

/// Barre d'onglets partagée par le shell et les pages de détail.
class AppBottomNavigationBar extends StatelessWidget {
  const AppBottomNavigationBar({
    required this.currentIndex,
    this.onDestinationSelected,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int>? onDestinationSelected;

  void _openDestination(BuildContext context, int index) {
    if (onDestinationSelected != null) {
      onDestinationSelected!(index);
      return;
    }

    context.go(switch (index) {
      0 => AppRoutes.home,
      1 => AppRoutes.news,
      2 => AppRoutes.events,
      _ => AppRoutes.churches,
    });
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) => _openDestination(context, index),
        destinations: const [
          NavigationDestination(
            icon: Icon(AppIcons.home),
            selectedIcon: Icon(AppIcons.homeActive),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(AppIcons.news),
            selectedIcon: Icon(AppIcons.newsActive),
            label: 'Actualités',
          ),
          NavigationDestination(
            icon: Icon(AppIcons.events),
            selectedIcon: Icon(AppIcons.eventsActive),
            label: 'Événements',
          ),
          NavigationDestination(
            icon: Icon(AppIcons.church),
            selectedIcon: Icon(AppIcons.churchActive),
            label: 'Mon église',
          ),
        ],
      ),
    );
  }
}
