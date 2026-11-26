import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/presentation/refreshable_scroll_view.dart';
import '../../../../core/presentation/skeleton.dart';
import '../../../../core/presentation/ui.dart';
import '../../../notifications/presentation/notification_bell.dart';
import '../../data/church_repository.dart';
import '../../domain/models/church.dart';
import '../widgets/church_avatar.dart';

class ChurchesPage extends ConsumerStatefulWidget {
  const ChurchesPage({this.showHeader = true, super.key});

  final bool showHeader;

  @override
  ConsumerState<ChurchesPage> createState() => _ChurchesPageState();
}

class _ChurchesPageState extends ConsumerState<ChurchesPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final churches = ref.watch(churchesProvider);

    return SafeArea(
      bottom: false,
      child: RefreshableScrollView(
        onRefresh: () => ref.refresh(churchesProvider.future),
        slivers: [
          if (widget.showHeader)
            const SliverToBoxAdapter(
              child: PageHeader(title: 'Églises', trailing: NotificationBell()),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: _SearchField(
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
          ),
          ...churches.when(
            loading: () => const [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 26, 20, 32),
                sliver: SliverToBoxAdapter(child: SkeletonRowsCard(count: 7)),
              ),
            ],
            error: (error, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorState(
                  error: error,
                  onRetry: () => ref.invalidate(churchesProvider),
                ),
              ),
            ],
            data: (all) {
              final visible = all.where((c) => c.matches(_query)).toList();
              if (visible.isEmpty) {
                return [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: AppIcons.searchEmpty,
                      title: 'Aucune église trouvée',
                      message: _query.isEmpty
                          ? null
                          : 'Aucun résultat pour « ${_query.trim()} ».',
                    ),
                  ),
                ];
              }
              return [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  sliver: SliverList.list(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 10),
                        child: Text(
                          '${visible.length} église${visible.length > 1 ? 's' : ''}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      AppCard(
                        child: Column(
                          children: withDividers([
                            for (final church in visible)
                              _ChurchTile(church: church),
                          ], indent: 78),
                        ),
                      ),
                    ],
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

class DirectoryPage extends StatelessWidget {
  const DirectoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Autres églises')),
      body: const ChurchesPage(showHeader: false),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide.none,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: AppShadows.soft,
      ),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => TextField(
          controller: controller,
          onChanged: onChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Nom, quartier, commune…',
            hintStyle: const TextStyle(color: AppColors.subtle),
            prefixIcon: const Icon(AppIcons.search, color: AppColors.muted),
            suffixIcon: controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Effacer',
                    icon: const Icon(AppIcons.close),
                    onPressed: () {
                      controller.clear();
                      onChanged('');
                    },
                  ),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
            border: border,
            enabledBorder: border,
            focusedBorder: border,
          ),
        ),
      ),
    );
  }
}

class _ChurchTile extends StatelessWidget {
  const _ChurchTile({required this.church});

  final Church church;

  @override
  Widget build(BuildContext context) {
    final subtitle = church.locationLine ?? church.districtName;
    return InkWell(
      onTap: () => context.push(AppRoutes.church(church.id), extra: church),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            ChurchAvatar(church: church),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    church.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(AppIcons.chevronRight, color: AppColors.subtle),
          ],
        ),
      ),
    );
  }
}
