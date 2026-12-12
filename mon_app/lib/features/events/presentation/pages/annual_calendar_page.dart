import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/presentation/ui.dart';
import '../../../membership/presentation/membership_provider.dart';
import '../../data/event_repository.dart';
import '../../domain/models/event.dart';
import '../../../../core/constants/app_icons.dart';

class AnnualCalendarPage extends ConsumerStatefulWidget {
  const AnnualCalendarPage({super.key});

  @override
  ConsumerState<AnnualCalendarPage> createState() => _AnnualCalendarPageState();
}

class _AnnualCalendarPageState extends ConsumerState<AnnualCalendarPage> {
  int _year = DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    final churchId = ref.watch(membershipProvider.select((profile) => profile.churchId));
    final provider = annualCalendarProvider(_year);
    return Scaffold(
      body: Column(
        children: [
          const DetailTopBar(title: 'Calendrier annuel'),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Année précédente',
                onPressed: _year > 1 ? () => setState(() => _year--) : null,
                icon: const Icon(AppIcons.chevronLeft),
              ),
              Text('$_year', style: Theme.of(context).textTheme.titleLarge),
              IconButton(
                tooltip: 'Année suivante',
                onPressed: _year < 9999 ? () => setState(() => _year++) : null,
                icon: const Icon(AppIcons.chevronRight),
              ),
            ],
          ),
          Expanded(
            child: churchId == null
                ? const EmptyState(
                    icon: AppIcons.church,
                    title: 'Choisissez une église dans votre profil',
                  )
                : ref.watch(provider).when(
                    loading: () => const LoadingState(),
                    error: (error, _) => ErrorState(
                      error: error,
                      onRetry: () => ref.invalidate(provider),
                    ),
                    data: (events) => events.isEmpty
                        ? const EmptyState(
                            icon: AppIcons.events,
                            title: 'Aucun événement cette année',
                          )
                        : _calendar(events),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _calendar(List<Event> events) {
    final months = <int, List<Event>>{};
    for (final event in events) {
      final start = event.startAt;
      final month = start == null
          ? 13
          : start.year < _year
          ? 1
          : start.year > _year
          ? 12
          : start.month;
      (months[month] ??= []).add(event);
    }
    return ListView(
      key: ValueKey(_year),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        for (final entry in months.entries) ...[
          SectionHeader(entry.key == 13 ? 'Dates à confirmer' : FrenchDates.month(entry.key)),
          AppCard(
            child: Column(
              children: withDividers([
                for (final event in entry.value)
                  ListTile(
                    leading: DateBadge(event.startAt),
                    title: Text(event.title),
                    subtitle: Text(event.when),
                    trailing: const Icon(AppIcons.chevronRight),
                    onTap: () => context.push(AppRoutes.event(event.id), extra: event),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ],
    );
  }
}
