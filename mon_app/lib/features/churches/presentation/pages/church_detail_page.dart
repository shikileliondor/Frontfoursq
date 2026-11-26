import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/presentation/external_actions.dart';
import '../../../../core/presentation/ui.dart';
import '../../data/church_repository.dart';
import '../../domain/models/church.dart';
import '../widgets/church_avatar.dart';

class ChurchDetailPage extends ConsumerWidget {
  const ChurchDetailPage({
    required this.id,
    this.initial,
    this.showDirectoryAction = false,
    this.showTopBar = true,
    this.footer,
    super.key,
  });

  final String id;
  final Church? initial;
  final bool showDirectoryAction;
  final bool showTopBar;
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
      if (church.phone != null)
        QuickAction(
          icon: AppIcons.phone,
          label: 'Appeler',
          onTap: () => open(() => ExternalActions.call(church.phone!)),
        ),
      if (church.whatsapp != null)
        QuickAction(
          icon: AppIcons.message,
          label: 'WhatsApp',
          color: AppColors.green,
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

    final rows = [
      if (church.fullAddress != null)
        InfoRow(
          icon: AppIcons.location,
          label: 'Adresse',
          value: church.fullAddress!,
          onTap: directions,
        ),
      if (church.schedule != null)
        InfoRow(icon: AppIcons.clock, label: 'Cultes', value: church.schedule!),
      if (church.pastorName != null)
        InfoRow(
          icon: AppIcons.person,
          label: 'Pasteur',
          value: church.pastorName!,
        ),
      if (church.phone != null)
        InfoRow(
          icon: AppIcons.phone,
          label: 'Téléphone',
          value: church.phone!,
          onTap: () => open(() => ExternalActions.call(church.phone!)),
        ),
    ];

    return Scaffold(
      body: CustomScrollView(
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
                  AppCard(
                    child: Column(children: withDividers(rows, indent: 70)),
                  )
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
                if (church.links.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  const SectionHeader('Sur internet'),
                  AppCard(
                    child: Column(
                      children: withDividers([
                        for (final MapEntry(key: label, value: url)
                            in church.links.entries)
                          InfoRow(
                            icon: AppIcons.link,
                            label: label,
                            value: url,
                            onTap: () => open(() => ExternalActions.web(url)),
                          ),
                      ], indent: 70),
                    ),
                  ),
                ],
                if (footer != null) ...[const SizedBox(height: 32), footer!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
