import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/presentation/cover_image.dart';
import '../../../../core/presentation/ui.dart';
import '../../domain/models/event.dart';

class TimingPill extends StatelessWidget {
  const TimingPill(this.timing, {super.key});

  final EventTiming timing;

  @override
  Widget build(BuildContext context) {
    return switch (timing) {
      EventTiming.ongoing => const Pill(
        label: 'En cours',
        icon: Icons.circle,
        color: AppColors.green,
        background: AppColors.greenSoft,
      ),
      EventTiming.past => const Pill(label: 'Terminé'),
      EventTiming.upcoming => const Pill(
        label: 'À venir',
        color: AppColors.blue,
        background: AppColors.blueSoft,
      ),
    };
  }
}

class EventCard extends StatelessWidget {
  const EventCard({required this.event, required this.onTap, super.key});

  final Event event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final place = event.place;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (event.coverUrl != null)
            AspectRatio(
              aspectRatio: 16 / 9,
              child: CoverImage(
                url: event.coverUrl,
                placeholderIcon: Icons.event_outlined,
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DateBadge(event.startAt),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (event.timing != EventTiming.upcoming)
                            TimingPill(event.timing),
                          ScopePill(event.scope),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        event.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      IconLine(Icons.schedule_rounded, event.when),
                      if (place != null) ...[
                        const SizedBox(height: 4),
                        IconLine(Icons.place_outlined, place),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Ligne compacte pour l'accueil.
class EventRow extends StatelessWidget {
  const EventRow({required this.event, required this.onTap, super.key});

  final Event event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final start = event.startAt;
    final subtitle =
        (start == null ? null : FrenchDates.relative(start)) ?? event.place;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 58,
                height: 58,
                child: CoverImage(
                  url: event.coverUrl,
                  showWhole: false,
                  placeholderIcon: Icons.event_outlined,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.subtle),
          ],
        ),
      ),
    );
  }
}
