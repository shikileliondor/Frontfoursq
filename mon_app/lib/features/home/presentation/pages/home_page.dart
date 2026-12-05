import '../../../../core/config/app_edition.dart';
import 'dart:async';

import '../../../discover/discover_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/presentation/cover_image.dart';
import '../../../../core/presentation/external_actions.dart';
import '../../../../core/presentation/refreshable_scroll_view.dart';
import '../../../../core/presentation/skeleton.dart';
import '../../../../core/presentation/ui.dart';
import '../../../daily_verse/daily_verse.dart';
import '../../../events/presentation/widgets/event_tiles.dart';
import '../../../meditation/meditation.dart';
import '../../../news/domain/models/news_article.dart';
import '../../../notifications/presentation/notification_bell.dart';
import '../../../membership/presentation/membership_provider.dart';
import '../../../news/presentation/widgets/news_tiles.dart';
import '../../../polls/poll_pages.dart';
import '../../data/home_repository.dart';
import '../../domain/models/home_snapshot.dart';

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
                      if (data.banners.isNotEmpty)
                        _BannerCarousel(banners: data.banners),
                      if (data.activePoll case final poll?) HomePollCard(poll: poll),
                      if (data.dailyVerse != null ||
                          data.dailyMeditation != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          child: _DailyInspirationCard(
                            verse: data.dailyVerse,
                            meditation: data.dailyMeditation,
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

class _DailyInspirationCard extends StatelessWidget {
  const _DailyInspirationCard({this.verse, this.meditation});

  final DailyVerse? verse;
  final Meditation? meditation;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.goldDark,
                  size: 19,
                ),
                SizedBox(width: 8),
                Text(
                  'Inspiration du jour',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (verse != null)
            _InspirationRow(
              icon: Icons.menu_book_rounded,
              iconColor: AppColors.red,
              iconBackground: AppColors.redSoft,
              eyebrow: 'Verset',
              title: '« ${verse!.text} »',
              subtitle: [verse!.reference, ?verse!.bibleVersion].join(' · '),
              actionLabel: 'Voir',
              onTap: () => context.push(AppRoutes.verses),
            ),
          if (verse != null && meditation != null)
            const Divider(height: 1, indent: 58, endIndent: 14),
          if (meditation != null)
            _InspirationRow(
              icon: Icons.wb_sunny_outlined,
              iconColor: AppColors.goldDark,
              iconBackground: AppColors.goldSoft,
              eyebrow: 'Méditation',
              title: meditation!.title,
              subtitle: meditation!.byline,
              actionLabel: 'Lire',
              onTap: () => context.push(AppRoutes.meditation(meditation!.id)),
            ),
        ],
      ),
    );
  }
}

class _InspirationRow extends StatelessWidget {
  const _InspirationRow({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.eyebrow,
    required this.title,
    required this.actionLabel,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String eyebrow;
  final String title;
  final String? subtitle;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        child: Row(
          children: [
            SoftIcon(
              icon,
              color: iconColor,
              background: iconBackground,
              size: 36,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    eyebrow,
                    style: TextStyle(
                      color: iconColor,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 5),
            Text(
              actionLabel,
              style: TextStyle(
                color: iconColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: iconColor, size: 18),
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membership = ref.watch(membershipProvider);
    // Edition pilote : une fois rattache, il n'y a pas d'autre eglise.
    final canChangeChurch =
        ref.watch(lockedChurchProvider) == null || membership.churchId == null;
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
                  AppEdition.name,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                InkWell(
                  onTap: canChangeChurch
                      ? () =>
                            ref.read(membershipProvider.notifier).restartSetup()
                      : null,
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
                      if (canChangeChurch)
                        const Icon(AppIcons.chevronRight, size: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const NotificationBell(compact: true),
          IconButton(
            constraints: const BoxConstraints.tightFor(width: 40, height: 40),
            padding: EdgeInsets.zero,
            iconSize: 20,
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
  final _controller = PageController(viewportFraction: 0.84);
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
        final cardWidth = constraints.maxWidth * 0.84 - 12;
        final imageHeight = cardWidth * 0.56;
        const textHeight = 94.0;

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
                            child: CoverImage(
                              url: article.coverUrl,
                              showWhole: true,
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                10,
                                14,
                                10,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ScopePill(article.scope),
                                  const SizedBox(height: 6),
                                  Text(
                                    article.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15.5,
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

/// Bannieres du panel : image plein cadre, titre et bouton facultatif.
class _BannerCarousel extends StatefulWidget {
  const _BannerCarousel({required this.banners});

  final List<HomeBanner> banners;

  @override
  State<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<_BannerCarousel> {
  final _controller = PageController(viewportFraction: 0.9);
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _startAutoScroll();
  }

  @override
  void didUpdateWidget(covariant _BannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banners.length != widget.banners.length) {
      _page = 0;
      _startAutoScroll();
    }
  }

  void _startAutoScroll() {
    _timer?.cancel();
    if (widget.banners.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_controller.hasClients) return;
      _controller.animateToPage(
        (_page + 1) % widget.banners.length,
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _open(HomeBanner banner) {
    if (banner.route case final route?) {
      context.push(route);
    } else if (banner.external case final url?) {
      openExternal(context, () => ExternalActions.web(url));
    }
  }

  @override
  Widget build(BuildContext context) {
    final banners = widget.banners;
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = (constraints.maxWidth * 0.9 - 12) * 9 / 16;
        return Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            children: [
              SizedBox(
                height: height,
                child: PageView.builder(
                  controller: _controller,
                  itemCount: banners.length,
                  onPageChanged: (page) => setState(() => _page = page),
                  itemBuilder: (context, index) {
                    final banner = banners[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        child: Material(
                          color: AppColors.navy,
                          child: InkWell(
                            onTap: banner.isTappable
                                ? () => _open(banner)
                                : null,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (banner.imageUrl != null)
                                  CoverImage(
                                    url: banner.imageUrl,
                                    showWhole: false,
                                  ),
                                const DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Color(0xCC0E1A3D),
                                      ],
                                      stops: [0.35, 1],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 16,
                                  right: 16,
                                  bottom: 14,
                                  child: _BannerText(banner: banner),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (banners.length > 1) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < banners.length; i++)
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
            ],
          ),
        );
      },
    );
  }
}

class _BannerText extends StatelessWidget {
  const _BannerText({required this.banner});

  final HomeBanner banner;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          banner.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            height: 1.25,
          ),
        ),
        if (banner.subtitle case final subtitle?) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
        if (banner.isTappable && banner.buttonText != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.red,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              banner.buttonText!,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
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
