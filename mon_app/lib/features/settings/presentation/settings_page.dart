import 'package:flutter/material.dart';
import '../../discover/discover_pages.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/constants/app_icons.dart';
import '../../../app/routes.dart';
import '../../membership/presentation/membership_provider.dart';
import '../../privacy/data/privacy_repository.dart';
import '../../privacy/presentation/consent_sheets.dart';

final _packageInfoProvider = FutureProvider<PackageInfo>(
  (ref) => PackageInfo.fromPlatform(),
);

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membership = ref.watch(membershipProvider);
    final package = ref.watch(_packageInfoProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(AppIcons.location),
            title: const Text('Mon district'),
            subtitle: Text(membership.districtName ?? 'Non renseigné'),
          ),
          ListTile(
            leading: const Icon(AppIcons.church),
            title: const Text('Mon église'),
            subtitle: Text(membership.churchName ?? 'Mode visiteur'),
          ),
          ListTile(
            leading: const Icon(AppIcons.change),
            title: const Text("Changer d'église"),
            onTap: () => ref.read(membershipProvider.notifier).restartSetup(),
          ),
          SwitchListTile(
            secondary: const Icon(AppIcons.bell),
            title: const Text('Notifications'),
            subtitle: const Text('National, votre district et votre église'),
            value: ref.watch(pushConsentProvider) ?? false,
            onChanged: (enabled) => setPushNotifications(ref, enabled),
          ),
          ListTile(
            leading: const Icon(AppIcons.person),
            title: const Text('Demande sur mes données'),
            subtitle: const Text('Accès, correction, suppression…'),
            onTap: () => context.push(AppRoutes.dataRequest),
          ),
          const Divider(),
          const ListTile(
            leading: Icon(AppIcons.privacy),
            title: Text('Politique de confidentialité'),
            subtitle: Text('Lien à renseigner'),
          ),
          ListTile(
            leading: const Icon(AppIcons.info),
            title: const Text('À propos'),
            subtitle: package.when(
              data: (info) =>
                  Text('Foursquare CI · ${info.version}+${info.buildNumber}'),
              loading: () => const Text('Foursquare CI'),
              error: (_, _) => const Text('Foursquare CI'),
            ),
          ),
          const Padding(padding: EdgeInsets.all(20), child: FollowUsBlock()),
        ],
      ),
    );
  }
}
