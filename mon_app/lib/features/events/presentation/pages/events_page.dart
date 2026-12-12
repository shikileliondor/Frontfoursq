import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/domain/scope.dart';
import '../../../../core/presentation/refreshable_scroll_view.dart';
import '../../../../core/presentation/skeleton.dart';
import '../../../../core/presentation/ui.dart';
import '../../../notifications/presentation/notification_bell.dart';
import '../../data/event_repository.dart';
import '../widgets/event_tiles.dart';

class EventsPage extends ConsumerStatefulWidget {
  const EventsPage({super.key});

  @override
  ConsumerState<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends ConsumerState<EventsPage> {
  bool _showPast = false;
  Scope? _scope;

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(eventsProvider);

    return SafeArea(
      bottom: false,
      child: RefreshableScrollView(
        onRefresh: () => ref.refresh(eventsProvider.future),
        slivers: [
          const SliverToBoxAdapter(
            child: PageHeader(
              title: 'Événements',
              trailing: NotificationBell(),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: OutlinedButton.icon(
                onPressed: () => context.push(AppRoutes.annualCalendar),
                icon: const Icon(AppIcons.calendar),
                label: const Text('Calendrier annuel'),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: _Segmented(
                labels: const ['À venir', 'Passés'],
                index: _showPast ? 1 : 0,
                onChanged: (i) => setState(() => _showPast = i == 1),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _ScopeFilter(
              selected: _scope,
              onChanged: (scope) => setState(() => _scope = scope),
            ),
          ),
          ...events.when(
            loading: () => const [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 32),
                sliver: SliverToBoxAdapter(
                  child: SkeletonList(
                    item: SkeletonImageCard(
                      aspectRatio: 16 / 9,
                      withDateBadge: true,
                    ),
                    count: 2,
                  ),
                ),
              ),
            ],
            error: (error, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorState(
                  error: error,
                  onRetry: () => ref.invalidate(eventsProvider),
                ),
              ),
            ],
            data: (all) {
              final timed = _showPast ? pastEvents(all) : upcomingEvents(all);
              final visible = _scope == null
                  ? timed
                  : timed.where((event) => event.scope == _scope).toList();
              if (visible.isEmpty) {
                return [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: AppIcons.events,
                      title: _showPast
                          ? 'Aucun événement passé'
                          : 'Aucun événement à venir',
                      message: _showPast
                          ? null
                          : 'Les prochains rendez-vous apparaîtront ici.',
                    ),
                  ),
                ];
              }
              return [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  sliver: SliverList.separated(
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final event = visible[index];
                      return EventCard(
                        event: event,
                        onTap: () => context.push(
                          AppRoutes.event(event.id),
                          extra: event,
                        ),
                      );
                    },
                  ),
                ),
              ];
            },
          ),
        ],
      ),
    );
  }
}

class _ScopeFilter extends StatelessWidget {
  const _ScopeFilter({required this.selected, required this.onChanged});

  final Scope? selected;
  final ValueChanged<Scope?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        children: [
          // « Mon église » en premier, avant « Tous ».
          _ScopeChip(
            label: Scope.church.label,
            color: AppColors.scope(Scope.church),
            selected: selected == Scope.church,
            onTap: () => onChanged(Scope.church),
          ),
          _ScopeChip(
            label: 'Tous',
            color: AppColors.ink,
            selected: selected == null,
            onTap: () => onChanged(null),
          ),
          for (final scope in Scope.values)
            if (scope != Scope.church)
              _ScopeChip(
                label: scope.label,
                color: AppColors.scope(scope),
                selected: selected == scope,
                onTap: () => onChanged(scope),
              ),
        ],
      ),
    );
  }
}

class _ScopeChip extends StatelessWidget {
  const _ScopeChip({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: color,
        backgroundColor: AppColors.surface,
        side: BorderSide(color: selected ? color : AppColors.border),
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppColors.body,
          fontWeight: FontWeight.w700,
        ),
        showCheckmark: false,
      ),
    );
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == index ? AppColors.red : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: i == index ? Colors.white : AppColors.muted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
