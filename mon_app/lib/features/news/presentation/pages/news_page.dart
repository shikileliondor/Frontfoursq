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
import '../../data/news_repository.dart';
import '../widgets/news_tiles.dart';

class NewsPage extends ConsumerStatefulWidget {
  const NewsPage({super.key});

  @override
  ConsumerState<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends ConsumerState<NewsPage> {
  Scope? _scope;

  @override
  Widget build(BuildContext context) {
    final news = ref.watch(newsListProvider);

    return SafeArea(
      bottom: false,
      child: RefreshableScrollView(
        onRefresh: () => ref.refresh(newsListProvider.future),
        slivers: [
          const SliverToBoxAdapter(
            child: PageHeader(
              title: 'Actualités',
              trailing: NotificationBell(),
            ),
          ),
          SliverToBoxAdapter(
            child: _ScopeFilter(
              selected: _scope,
              onChanged: (scope) => setState(() => _scope = scope),
            ),
          ),
          ...news.when(
            loading: () => const [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 32),
                sliver: SliverToBoxAdapter(
                  child: SkeletonList(item: SkeletonImageCard()),
                ),
              ),
            ],
            error: (error, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorState(
                  error: error,
                  onRetry: () => ref.invalidate(newsListProvider),
                ),
              ),
            ],
            data: (articles) {
              final visible = _scope == null
                  ? articles
                  : articles.where((a) => a.scope == _scope).toList();
              if (visible.isEmpty) {
                return [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: AppIcons.news,
                      title: 'Aucune actualité',
                      message: _scope == null
                          ? 'Les prochaines nouvelles apparaîtront ici.'
                          : 'Rien au niveau ${_scope!.label} pour le moment.',
                    ),
                  ),
                ];
              }
              return [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  sliver: SliverList.separated(
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final article = visible[index];
                      return NewsCard(
                        article: article,
                        onTap: () => context.push(
                          AppRoutes.article(article.id),
                          extra: article,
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
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
        children: [
          // « Mon église » en premier, avant « Tous ».
          _FilterChip(
            label: Scope.church.label,
            color: AppColors.scope(Scope.church),
            selected: selected == Scope.church,
            onTap: () => onChanged(Scope.church),
          ),
          _FilterChip(
            label: 'Tous',
            color: AppColors.ink,
            selected: selected == null,
            onTap: () => onChanged(null),
          ),
          for (final scope in Scope.values)
            if (scope != Scope.church)
              _FilterChip(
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
      child: Material(
        color: selected ? color : AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: selected ? color : AppColors.border),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.body,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
