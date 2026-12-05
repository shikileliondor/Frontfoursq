import '../../../../app/routes.dart';
import '../../../../core/config/app_edition.dart';
import '../../../events/domain/models/event.dart';
import '../../../meditation/meditation.dart';
import '../../../discover/discover.dart';
import '../../../daily_verse/daily_verse.dart';
import '../../../news/domain/models/news_article.dart';
import '../../../polls/polls.dart';

/// Tout l'accueil, servi en une requete par `GET /home`.
class HomeSnapshot {
  const HomeSnapshot({
    this.headlines = const [],
    this.latestNews = const [],
    this.upcomingEvents = const [],
    this.banners = const [],
    this.dailyVerse,
    this.dailyMeditation,
    this.socialLinks = const SocialLinks(),
    this.donationUrl,
    this.activePoll,
    this.launchChurch,
  });

  /// Verset et meditation du jour : nationaux, `null` s'il n'y en a pas.
  final DailyVerse? dailyVerse;
  final Meditation? dailyMeditation;
  final SocialLinks socialLinks;

  /// Lien de don externe (Wave…), `null` s'il n'y en a pas.
  final String? donationUrl;
  final Poll? activePoll;

  /// Eglise proposee au premier lancement, reglee dans le panel
  /// (Parametres > `launch_church_id`). `null` : aucune suggestion.
  final LockedChurch? launchChurch;

  /// Carrousel de bannieres gere dans le panel (deja filtre par dates).
  final List<HomeBanner> banners;

  /// Le carrousel « À la une ».
  final List<NewsArticle> headlines;
  final List<NewsArticle> latestNews;
  final List<Event> upcomingEvents;

  /// Les dernieres actualites qui ne sont pas deja dans le carrousel.
  List<NewsArticle> get recentNews {
    final shown = headlines.map((a) => a.id).toSet();
    return latestNews.where((a) => !shown.contains(a.id)).toList();
  }
}

/// Une banniere de l'accueil (`banners` de `GET /home`).
class HomeBanner {
  const HomeBanner({
    required this.id,
    required this.title,
    this.subtitle,
    this.buttonText,
    this.imageUrl,
    this.linkType = 'NONE',
    this.newsId,
    this.eventId,
    this.churchId,
    this.externalUrl,
  });

  final String id;
  final String title;
  final String? subtitle;
  final String? buttonText;
  final String? imageUrl;

  /// `NONE`, `NEWS`, `EVENT`, `CHURCH` ou `EXTERNAL`.
  final String linkType;
  final String? newsId;
  final String? eventId;
  final String? churchId;
  final String? externalUrl;

  /// Page interne ouverte au toucher ; les routes de detail acceptent l'id.
  String? get route => switch (linkType) {
    'NEWS' when newsId != null => AppRoutes.article(newsId!),
    'EVENT' when eventId != null => AppRoutes.event(eventId!),
    'CHURCH' when churchId != null => AppRoutes.church(churchId!),
    _ => null,
  };

  /// Lien externe ouvert hors de l'app.
  String? get external => linkType == 'EXTERNAL' ? externalUrl : null;

  bool get isTappable => route != null || external != null;
}
