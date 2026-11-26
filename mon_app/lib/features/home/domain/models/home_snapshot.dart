import '../../../events/domain/models/event.dart';
import '../../../news/domain/models/news_article.dart';

/// Tout l'accueil, servi en une requete par `GET /home`.
class HomeSnapshot {
  const HomeSnapshot({
    this.headlines = const [],
    this.latestNews = const [],
    this.upcomingEvents = const [],
  });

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
