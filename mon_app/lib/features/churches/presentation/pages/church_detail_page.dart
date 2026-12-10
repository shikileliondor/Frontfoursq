import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/presentation/external_actions.dart';
import '../../../../core/presentation/social_icons.dart';
import '../../../../core/presentation/ui.dart';
import '../../data/church_repository.dart';
import '../../domain/models/church.dart';
import '../../../home/data/home_repository.dart';
import '../widgets/pastoral_team.dart';
import '../widgets/church_avatar.dart';

class ChurchDetailPage extends ConsumerWidget {
  const ChurchDetailPage({
    required this.id,
    this.initial,
    this.showDirectoryAction = false,
    this.showTopBar = true,
    this.onRefresh,
    this.footer,
    super.key,
  });

  final String id;
  final Church? initial;
  final bool showDirectoryAction;
  final bool showTopBar;
  final Future<void> Function()? onRefresh;
  final Widget? footer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = initial == null ? ref.watch(churchProvider(id)) : null;
    final church = initial ?? detail?.value;

    if (church == null) {
      return Scaffold(
        body: Column(
          children: [
            if (showTopBar)
              const DetailTopBar()
            else
              SizedBox(height: MediaQuery.paddingOf(context).top + 16),
            Expanded(
              child: detail?.hasError ?? false
                  ? ErrorState(
                      error: detail?.error,
                      onRetry: () => ref.invalidate(churchProvider(id)),
                    )
                  : const LoadingState(),
            ),
          ],
        ),
      );
    }

    void open(Future<bool> Function() action) => openExternal(context, action);
    void directions() => open(
      () => ExternalActions.directions(
        latitude: church.latitude,
        longitude: church.longitude,
        query: "${church.name}, ${church.fullAddress ?? ''}, Côte d'Ivoire",
      ),
    );

    // Mon eglise : a defaut d'un lien propre a l'eglise, celui de `/home`.
    final donationUrl =
        church.donationUrl ??
        (showDirectoryAction ? ref.watch(donationUrlProvider) : null);

    final actions = [
      if (church.hasDirections)
        QuickAction(
          icon: AppIcons.directions,
          label: 'Itinéraire',
          color: AppColors.blue,
          onTap: directions,
        ),
      if (showDirectoryAction)
        QuickAction(
          icon: AppIcons.church,
          label: 'Autres églises',
          color: AppColors.red,
          onTap: () => context.push(AppRoutes.directory),
        ),
      if (donationUrl != null)
        QuickAction(
          key: const Key('church-donate'),
          icon: LucideIcons.handHeart,
          label: 'Faire un don',
          color: AppColors.goldDark,
          // Toujours hors de l'app : Wave ou le navigateur.
          onTap: () => open(() => ExternalActions.web(donationUrl)),
        ),
      if (church.phone != null)
        QuickAction(
          icon: AppIcons.phone,
          label: 'Appeler',
          onTap: () => open(() => ExternalActions.call(church.phone!)),
        ),
      if (church.whatsapp != null)
        QuickAction.network(
          SocialNetwork.whatsapp,
          label: 'WhatsApp',
          onTap: () => open(() => ExternalActions.whatsApp(church.whatsapp!)),
        ),
      if (church.email != null)
        QuickAction(
          icon: AppIcons.mail,
          label: 'E-mail',
          color: AppColors.purple,
          onTap: () => open(() => ExternalActions.email(church.email!)),
        ),
    ];

    final networks = SocialNetwork.values.asNameMap();
    final socialLinks = {
      for (final MapEntry(key: key, value: url) in church.links.entries)
        ?networks[key]: url,
    };

    final rows = [
      if (church.fullAddress != null)
        InfoRow(
          icon: AppIcons.location,
          label: 'Adresse',
          value: church.fullAddress!,
          onTap: directions,
        ),
      if (church.schedule != null) _ScheduleInfoRow(church.schedule!),
      if (church.pastorName case final pastor?)
        PastorRow(
          label: 'Pasteur',
          name: pastor,
          photoUrl: church.pastorPhotoUrl,
          thumbUrl: church.pastorPhotoThumbUrl,
        ),
      if (church.assistantPastorName case final assistant?)
        PastorRow(
          label: 'Pasteur adjoint',
          name: assistant,
          photoUrl: church.assistantPastorPhotoUrl,
          thumbUrl: church.assistantPastorPhotoThumbUrl,
        ),
      if (church.phone != null)
        InfoRow(
          icon: AppIcons.phone,
          label: 'Téléphone',
          value: church.phone!,
          onTap: () => open(() => ExternalActions.call(church.phone!)),
        ),
    ];

    final content = CustomScrollView(
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      slivers: [
        if (showTopBar)
          const SliverToBoxAdapter(child: DetailTopBar())
        else
          SliverToBoxAdapter(
            child: SizedBox(height: MediaQuery.paddingOf(context).top + 16),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
          sliver: SliverList.list(
            children: [
              Center(child: ChurchAvatar(church: church, size: 88)),
              const SizedBox(height: 16),
              Text(
                church.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  height: 1.2,
                ),
              ),
              if (church.locationLine != null) ...[
                const SizedBox(height: 6),
                Text(
                  church.locationLine!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (church.districtName != null) ...[
                const SizedBox(height: 12),
                Center(child: Pill(label: church.districtName!)),
              ],
              const SizedBox(height: 24),
              if (actions.isNotEmpty) ...[
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Wrap(
                    alignment: WrapAlignment.spaceEvenly,
                    runSpacing: 8,
                    children: actions,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (rows.isNotEmpty)
                AppCard(child: Column(children: withDividers(rows, indent: 70)))
              else
                const AppCard(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      SoftIcon(
                        AppIcons.info,
                        color: AppColors.blue,
                        background: AppColors.blueSoft,
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Les horaires et contacts de cette église seront bientôt disponibles.',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.muted,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (church.leaders.isNotEmpty) ...[
                const SizedBox(height: 28),
                const SectionHeader('Équipe pastorale et responsable'),
                PastoralTeam(
                  key: const Key('church-leaders'),
                  leaders: church.leaders,
                ),
              ],
              if (church.description != null) ...[
                const SizedBox(height: 28),
                const SectionHeader('À propos'),
                Text(
                  church.description!,
                  style: const TextStyle(
                    fontSize: 15.5,
                    color: AppColors.body,
                    height: 1.65,
                  ),
                ),
              ],
              if (socialLinks.isNotEmpty) ...[
                const SizedBox(height: 28),
                const SectionHeader('Sur internet'),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  child: SocialLinksBar(
                    key: const Key('church-social-links'),
                    links: socialLinks,
                    onOpen: (url) => open(() => ExternalActions.web(url)),
                  ),
                ),
              ],
              if (footer != null) ...[const SizedBox(height: 32), footer!],
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      body: onRefresh == null
          ? content
          : RefreshIndicator(onRefresh: onRefresh!, child: content),
    );
  }
}

class _ScheduleInfoRow extends StatelessWidget {
  const _ScheduleInfoRow(this.schedule);

  final String schedule;

  List<String> get _lines {
    var lines = schedule
        .split(RegExp(r'\r?\n|\s*;\s*|\s+\|\s+|\s+/\s+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.length == 1) {
      lines = schedule
          .split(
            RegExp(
              r',\s*(?=(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)\b)',
              caseSensitive: false,
            ),
          )
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
    }
    return lines;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SoftIcon(
            AppIcons.clock,
            color: AppColors.navy,
            background: AppColors.surfaceMuted,
            size: 40,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cultes',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.subtle,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 7),
                for (final (index, line) in _lines.indexed) ...[
                  if (index > 0) const SizedBox(height: 7),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(top: 7),
                        decoration: const BoxDecoration(
                          color: AppColors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          line,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
