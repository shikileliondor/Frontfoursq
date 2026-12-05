import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../app/app_shell.dart';
import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/config/app_edition.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/network/api_config.dart';
import '../../../core/presentation/external_actions.dart';
import '../../../core/presentation/ui.dart';
import '../../discover/discover_pages.dart';
import '../../home/data/home_repository.dart';
import '../../membership/presentation/membership_provider.dart';
import '../../privacy/data/privacy_repository.dart';
import '../../privacy/presentation/consent_sheets.dart';

final _packageInfoProvider = FutureProvider<PackageInfo>(
  (ref) => PackageInfo.fromPlatform(),
);

/// Chaque bloc ecoute seulement son provider : basculer les notifications
/// ne reconstruit pas l'eglise, la version ou les liens.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      bottomNavigationBar: AppBottomNavigationBar(currentIndex: 0),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: DetailTopBar(title: 'Paramètres')),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate.fixed([
                _MembershipCard(),
                SizedBox(height: 28),
                SectionHeader('Préférences'),
                _PreferencesCard(),
                SizedBox(height: 28),
                SectionHeader('Confidentialité'),
                _PrivacyCard(),
                SizedBox(height: 28),
                FollowUsBlock(),
                SizedBox(height: 28),
                _AboutFooter(),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Eglise et district en tete, avec le changement juste dessous.
class _MembershipCard extends ConsumerWidget {
  const _MembershipCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membership = ref.watch(membershipProvider);
    // Edition REVAPP : l'app est celle de son eglise, rien a changer.
    final canChange = ref.watch(lockedChurchProvider) == null;
    return AppCard(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const SoftIcon(AppIcons.church, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mon église',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.subtle,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        membership.churchName ?? 'Mode visiteur',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      IconLine(
                        AppIcons.location,
                        membership.districtName ?? 'District non renseigné',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (canChange) ...[
            const Divider(indent: 16, endIndent: 16),
            _SettingsTile(
              icon: AppIcons.change,
              title: "Changer d'église",
              onTap: () =>
                  ref.read(membershipProvider.notifier).restartSetup(),
            ),
          ],
        ],
      ),
    );
  }
}

class _PreferencesCard extends ConsumerWidget {
  const _PreferencesCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final donationUrl = ref.watch(donationUrlProvider);
    return AppCard(
      child: Column(
        children: withDividers([
          const _NotificationsTile(),
          if (donationUrl != null)
            _SettingsTile(
              icon: LucideIcons.handHeart,
              color: AppColors.goldDark,
              title: 'Faire un don',
              subtitle: "Soutenir l'œuvre",
              external: true,
              // Toujours hors de l'app : Wave ou le navigateur.
              onTap: () =>
                  openExternal(context, () => ExternalActions.web(donationUrl)),
            ),
        ], indent: 70),
      ),
    );
  }
}

/// Interrupteur des notifications. Bloque pendant la demande d'autorisation
/// du systeme et previent si elle a ete refusee, au lieu de rester muet.
class _NotificationsTile extends ConsumerStatefulWidget {
  const _NotificationsTile();

  @override
  ConsumerState<_NotificationsTile> createState() => _NotificationsTileState();
}

class _NotificationsTileState extends ConsumerState<_NotificationsTile> {
  var _busy = false;

  Future<void> _toggle(bool enable) async {
    if (_busy) return;
    setState(() => _busy = true);
    String? problem;
    try {
      await setPushNotifications(ref, enable);
      if (mounted && enable && ref.read(pushConsentProvider) != true) {
        problem =
            'Autorisez les notifications pour cette app dans les réglages '
            'du téléphone.';
      }
    } catch (error) {
      debugPrint('[Settings] Notifications non modifiees : $error');
      problem = 'Impossible de modifier les notifications. Réessayez.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (problem != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = ref.watch(pushConsentProvider) ?? false;
    final hasChurch = ref.watch(
      membershipProvider.select((membership) => membership.churchId != null),
    );
    return MergeSemantics(
      child: _SettingsTile(
        icon: enabled ? LucideIcons.bellRing : LucideIcons.bellOff,
        color: enabled ? AppColors.red : AppColors.navy,
        title: 'Notifications',
        subtitle: hasChurch
            ? 'National, votre district et votre église'
            : 'Informations nationales',
        onTap: _busy ? null : () => _toggle(!enabled),
        trailing: Switch.adaptive(
          value: enabled,
          onChanged: _busy ? null : _toggle,
        ),
      ),
    );
  }
}

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  static IconData _icon(LegalPage page) => switch (page) {
    LegalPage.privacy => LucideIcons.shieldCheck,
    LegalPage.cookies => LucideIcons.cookie,
    LegalPage.legal => LucideIcons.landmark,
    LegalPage.terms => LucideIcons.fileText,
  };

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: withDividers([
          _SettingsTile(
            icon: LucideIcons.userRoundCog,
            color: AppColors.blue,
            title: 'Exercer mes droits',
            subtitle: 'Accès, correction, suppression…',
            onTap: () => context.push(AppRoutes.dataRequest),
          ),
          for (final page in LegalPage.values)
            _SettingsTile(
              icon: _icon(page),
              title: page.title,
              external: true,
              onTap: () =>
                  openExternal(context, () => ExternalActions.web(page.url)),
            ),
        ], indent: 70),
      ),
    );
  }
}

/// Nom de l'app et version, discrets en bas de page.
class _AboutFooter extends ConsumerWidget {
  const _AboutFooter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(_packageInfoProvider).value;
    return Column(
      children: [
        const Text(
          AppEdition.fullName,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: AppColors.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (info != null) ...[
          const SizedBox(height: 2),
          Text(
            'Version ${info.version} (${info.buildNumber})',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.subtle),
          ),
        ],
      ],
    );
  }
}

/// Ligne de reglage : pastille d'icone, titre, sous-titre et fin de ligne
/// (fleche, lien externe ou interrupteur).
class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.color = AppColors.navy,
    this.external = false,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color color;
  final bool external;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final trailing =
        this.trailing ??
        switch ((onTap, external)) {
          (null, _) => null,
          (_, true) => const Icon(
            AppIcons.link,
            size: 18,
            color: AppColors.subtle,
          ),
          (_, false) => const Icon(
            AppIcons.chevronRight,
            color: AppColors.subtle,
          ),
        };
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            SoftIcon(
              icon,
              color: color,
              background: color == AppColors.navy
                  ? AppColors.surfaceMuted
                  : color.withValues(alpha: 0.1),
              size: 40,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.muted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing],
          ],
        ),
      ),
    );
  }
}
