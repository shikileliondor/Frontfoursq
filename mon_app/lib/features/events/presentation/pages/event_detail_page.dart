import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_edition.dart';
import '../../../../app/app_shell.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/presentation/cover_image.dart';
import '../../../../core/presentation/external_actions.dart';
import '../../../../core/presentation/social_icons.dart';
import '../../../../core/presentation/ui.dart';
import '../../../membership/presentation/membership_provider.dart';
import '../../data/event_repository.dart';
import '../../domain/models/event.dart';
import '../widgets/event_tiles.dart';
import '../widgets/event_registration_section.dart';

class EventDetailPage extends ConsumerWidget {
  const EventDetailPage({required this.id, this.initial, super.key});

  final String id;
  final Event? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(eventProvider(id));
    final event = detail.value ?? initial;
    final churchId = ref.watch(membershipProvider.select((profile) => profile.churchId));

    if (event == null) {
      return Scaffold(
        bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 2),
        body: Column(
          children: [
            const DetailTopBar(),
            Expanded(
              child: detail.hasError
                  ? ErrorState(
                      error: detail.error,
                      onRetry: () => ref.invalidate(eventProvider(id)),
                    )
                  : const LoadingState(),
            ),
          ],
        ),
      );
    }

    final start = event.startAt;
    final end = event.endAt;
    final hasPlace = event.latitude != null || event.fullAddress != null;
    final actions = [
      if (hasPlace)
        QuickAction(
          icon: AppIcons.directions,
          label: 'Itinéraire',
          color: AppColors.blue,
          onTap: () => openExternal(
            context,
            () => ExternalActions.directions(
              latitude: event.latitude,
              longitude: event.longitude,
              query: "${event.fullAddress}, Côte d'Ivoire",
            ),
          ),
        ),
      QuickAction.network(
        SocialNetwork.whatsapp,
        label: 'Partager',
        onTap: () => openExternal(
          context,
          () => ExternalActions.shareToWhatsApp(_eventShareText(event)),
        ),
      ),
      if (event.contactPhone != null)
        QuickAction(
          icon: AppIcons.phone,
          label: 'Appeler',
          onTap: () => openExternal(
            context,
            () => ExternalActions.call(event.contactPhone!),
          ),
        ),
      if (event.whatsapp != null)
        QuickAction.network(
          SocialNetwork.whatsapp,
          label: 'WhatsApp',
          onTap: () => openExternal(
            context,
            () => ExternalActions.whatsApp(event.whatsapp!),
          ),
        ),
    ];

    return Scaffold(
      bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 2),
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: DetailTopBar()),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
            sliver: SliverList.list(
              children: [
                if (event.coverUrl != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: CoverImage(url: event.coverUrl),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [TimingPill(event.timing), ScopePill(event.scope)],
                ),
                const SizedBox(height: 14),
                Text(
                  event.title,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 20),
                AppCard(
                  child: Column(
                    children: withDividers([
                      InfoRow(
                        icon: AppIcons.events,
                        label: 'Date',
                        value: start == null
                            ? 'À confirmer'
                            : FrenchDates.range(start, end),
                      ),
                      if (start != null && !FrenchDates.isAllDay(start, end))
                        InfoRow(
                          icon: AppIcons.clock,
                          label: 'Heure',
                          value: FrenchDates.time(start),
                        ),
                      if (event.fullAddress != null)
                        InfoRow(
                          icon: AppIcons.location,
                          label: 'Lieu',
                          value: event.fullAddress!,
                        ),
                      if (event.organizer != null)
                        InfoRow(
                          icon: AppIcons.users,
                          label: 'Organisateur',
                          value: event.organizer!,
                        ),
                    ], indent: 70),
                  ),
                ),
                if (detail.value != null)
                  EventRegistrationSection(
                    key: ValueKey((event.id, churchId)),
                    event: event,
                    routeId: id,
                  ),
                if (detail.hasError)
                  TextButton.icon(
                    onPressed: () => ref.invalidate(eventProvider(id)),
                    icon: const Icon(AppIcons.retry),
                    label: const Text('Réessayer de charger la fiche'),
                  )
                else if (detail.isLoading && detail.value == null)
                  const LinearProgressIndicator(),
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  AppCard(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Wrap(
                      alignment: WrapAlignment.spaceEvenly,
                      runSpacing: 8,
                      children: actions,
                    ),
                  ),
                ],
                if (event.description != null) ...[
                  const SizedBox(height: 28),
                  const SectionHeader('À propos'),
                  Text(
                    event.description!,
                    style: const TextStyle(
                      fontSize: 15.5,
                      color: AppColors.body,
                      height: 1.65,
                    ),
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

String _eventShareText(Event event) {
  return [
    'Événement ${AppEdition.name}',
    event.title,
    event.when,
    if (event.place != null) event.place!,
    if (event.description != null && event.description!.trim().isNotEmpty)
      event.description!.trim(),
  ].join('\n\n');
}
