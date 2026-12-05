import 'package:flutter/material.dart';
import '../../../core/config/app_edition.dart';
import '../../discover/discover_pages.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../app/app_shell.dart';
import '../../../app/routes.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/network/api_config.dart';
import '../../../core/presentation/external_actions.dart';
import '../../home/data/home_repository.dart';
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
    final donationUrl = ref.watch(donationUrlProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 0),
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
            // Edition pilote : une seule eglise, a confirmer ou a retirer.
            title: Text(
              ref.watch(lockedChurchProvider) == null
                  ? "Changer d'église"
                  : 'Gérer mon rattachement',
            ),
            onTap: () => ref.read(membershipProvider.notifier).restartSetup(),
          ),
          SwitchListTile(
            secondary: const Icon(AppIcons.bell),
            title: const Text('Notifications'),
            subtitle: const Text('National, votre district et votre église'),
            value: ref.watch(pushConsentProvider) ?? false,
            onChanged: (enabled) => setPushNotifications(ref, enabled),
          ),
          if (donationUrl != null)
            ListTile(
              leading: const Icon(LucideIcons.handHeart),
              title: const Text('Faire un don'),
              subtitle: const Text("Soutenir l'œuvre"),
              // Toujours hors de l'app : Wave ou le navigateur.
              onTap: () =>
                  openExternal(context, () => ExternalActions.web(donationUrl)),
            ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'Confidentialité',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          ListTile(
            leading: const Icon(AppIcons.person),
            title: const Text('Exercer mes droits'),
            subtitle: const Text('Accès, correction, suppression…'),
            onTap: () => context.push(AppRoutes.dataRequest),
          ),
          for (final page in LegalPage.values)
            ListTile(
              leading: const Icon(AppIcons.privacy),
              title: Text(page.title),
              trailing: const Icon(Icons.open_in_new, size: 18),
              onTap: () =>
                  openExternal(context, () => ExternalActions.web(page.url)),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(AppIcons.info),
            title: const Text('À propos'),
            subtitle: package.when(
              data: (info) => Text(
                '${AppEdition.name} · ${info.version}+${info.buildNumber}',
              ),
              loading: () => const Text(AppEdition.name),
              error: (_, _) => const Text(AppEdition.name),
            ),
          ),
          const Padding(padding: EdgeInsets.all(20), child: FollowUsBlock()),
        ],
      ),
    );
  }
}
