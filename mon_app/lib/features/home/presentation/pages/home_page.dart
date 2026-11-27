import 'dart:async';

import '../../../meditation/meditation_pages.dart';
import '../../../discover/discover_pages.dart';
import '../../../daily_verse/verse_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/presentation/cover_image.dart';
import '../../../../core/presentation/refreshable_scroll_view.dart';
import '../../../../core/presentation/skeleton.dart';
import '../../../../core/presentation/ui.dart';
import '../../../events/presentation/widgets/event_tiles.dart';
import '../../../news/domain/models/news_article.dart';
import '../../../notifications/presentation/notification_bell.dart';
import '../../../membership/presentation/membership_provider.dart';
import '../../../news/presentation/widgets/news_tiles.dart';
import '../../data/home_repository.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(homeProvider);

    return SafeArea(
      bottom: false,
      child: RefreshableScrollView(
        onRefresh: () => ref.refresh(homeProvider.future),
        slivers: [
          const SliverToBoxAdapter(child: _Header()),
          ...home.when(
            loading: () => const [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 32),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SkeletonSectionTitle(),
                      SkeletonImageCard(aspectRatio: 4 / 3),
                      SizedBox(height: 28),
                      SkeletonSectionTitle(),
                      SkeletonRowsCard(count: 2, leadingSize: 52),
                      SizedBox(height: 28),
                      SkeletonSectionTitle(),
                      SkeletonRowsCard(count: 2, leadingSize: 64),
                    ],
                  ),
                ),
              ),
            ],
            error: (error, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorState(
                  error: error,
                  onRetry: () => ref.invalidate(homeProvider),
                ),
              ),
            ],
            data: (data) {
              final recent = data.recentNews.take(4);
              return [
                SliverPadding(
                  padding: const EdgeInsets.only(top: 8, bottom: 32),
                  sliver: SliverList.list(
                    children: [
                      if (data.dailyVerse != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                          child: DailyVerseCard(verse: data.dailyVerse!),
                        ),
                      if (data.dailyMeditation != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          child: MeditationCard(
                            meditation: data.dailyMeditation!,
                          ),
                        ),
                      if (data.headlines.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: SectionHeader('À la une'),
                        ),
                        _HeadlineCarousel(articles: data.headlines),
                        const SizedBox(height: 24),
                      ],
                      _Section(
                        title: 'Prochains événements',
                        onAction: () => context.go(AppRoutes.events),
                        child: data.upcomingEvents.isEmpty
                            ? const _NoEventCard()
                            : AppCard(
                                child: Column(
                                  children: withDividers([
                                    for (final event
                                        in data.upcomingEvents.take(3))
                                      EventRow(
                                        event: event,
                                        onTap: () => context.push(
                                          AppRoutes.event(event.id),
                                          extra: event,
                                        ),
                                      ),
                                  ]),
                                ),
                              ),
                      ),
                      if (recent.isNotEmpty) ...[
                        const SizedBox(height: 28),
                        _Section(
                          title: 'Dernières actualités',
                          onAction: () => context.go(AppRoutes.news),
                          child: AppCard(
                            child: Column(
                              children: withDividers([
                                for (final article in recent)
                                  NewsRow(
                                    article: article,
                                    onTap: () => _openArticle(context, article),
                                  ),
                              ]),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 28),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            DiscoverTile(),
                            SizedBox(height: 16),
                            _FindChurchCard(),
                          ],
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

void _openArticle(BuildContext context, NewsArticle article) {
  context.push(AppRoutes.article(article.id), extra: article);
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membership = ref.watch(membershipProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: AppShadows.soft,
            ),
            child: Image.asset(AppAssets.logo, fit: BoxFit.contain),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Foursquare CI',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                InkWell(
                  onTap: () =>
                      ref.read(membershipProvider.notifier).restartSetup(),
                  child: Row(
                    children: [
                      const Icon(AppIcons.location, size: 16),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          membership.churchName ?? 'Choisir mon église',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(AppIcons.chevronRight, size: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const NotificationBell(),
          IconButton(
            onPressed: () => context.push(AppRoutes.settings),
            icon: const Icon(AppIcons.settings),
            tooltip: 'Paramètres',
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.onAction});

  final String title;
  final Widget child;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title, onAction: onAction),
          child,
        ],
      ),
    );
  }
}

class _HeadlineCarousel extends StatefulWidget {
  const _HeadlineCarousel({required this.articles});

  final List<NewsArticle> articles;

  @override
  State<_HeadlineCarousel> createState() => _HeadlineCarouselState();
}

class _HeadlineCarouselState extends State<_HeadlineCarousel> {
  final _controller = PageController(viewportFraction: 0.88);
  Timer? _autoScrollTimer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _startAutoScroll();
  }

  @override
  void didUpdateWidget(covariant _HeadlineCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.articles.length != widget.articles.length) {
      _page = 0;
      _startAutoScroll();
    }
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    if (widget.articles.length < 2) return;
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_controller.hasClients) return;
      final nextPage = (_page + 1) % widget.articles.length;
      _controller.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final articles = widget.articles;
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth * 0.88 - 12;
        final imageHeight = cardWidth * 0.72;
        const textHeight = 112.0;

        return Column(
          children: [
            SizedBox(
              height: imageHeight + textHeight + 20,
              child: PageView.builder(
                controller: _controller,
                itemCount: articles.length,
                onPageChanged: (page) => setState(() => _page = page),
                itemBuilder: (context, index) {
                  final article = articles[index];
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(6, 0, 6, 20),
                    child: AppCard(
                      radius: AppRadius.xl,
                      onTap: () => _openArticle(context, article),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: imageHeight,
                            width: double.infinity,
                            child: CoverImage(url: article.coverUrl),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                14,
                                18,
                                14,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ScopePill(article.scope),
                                  const SizedBox(height: 8),
                                  Text(
                                    article.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      height: 1.3,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (articles.length > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < articles.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: i == _page ? 20 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: i == _page ? AppColors.red : AppColors.border,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _NoEventCard extends StatelessWidget {
  const _NoEventCard();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      padding: EdgeInsets.all(16),
      child: Row(
        children: [
          SoftIcon(
            AppIcons.events,
            color: AppColors.blue,
            background: AppColors.blueSoft,
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aucun événement à venir',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 2),
                Text(
                  'Les prochains rendez-vous apparaîtront ici.',
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FindChurchCard extends StatelessWidget {
  const _FindChurchCard();

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.xl);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.lifted,
        gradient: const LinearGradient(
          colors: [AppColors.navy, Color(0xFF1D3478)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: () => context.push(AppRoutes.directory),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _Dot(AppColors.red),
                          _Dot(AppColors.blue),
                          _Dot(AppColors.gold),
                          _Dot(AppColors.purple),
                        ],
                      ),
                      SizedBox(height: 14),
                      Text(
                        'Trouver une église',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Les communautés Foursquare près de chez vous',
                        style: TextStyle(
                          color: Color(0xB3FFFFFF),
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(AppIcons.forward, color: AppColors.navy),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      margin: const EdgeInsets.only(right: 5),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
