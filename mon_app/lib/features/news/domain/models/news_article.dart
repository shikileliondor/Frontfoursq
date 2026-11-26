import '../../../../core/domain/scope.dart';

class NewsArticle {
  const NewsArticle({
    required this.id,
    required this.title,
    this.slug = '',
    this.excerpt,
    this.content,
    this.scope,
    this.sourceLabel,
    this.publishedAt,
    this.coverUrl,
  });

  final String id;
  final String slug;
  final String title;
  final String? excerpt;

  /// Absent des listes : seul `GET /news/{id}` renvoie le texte complet.
  final String? content;
  final Scope? scope;
  final String? sourceLabel;
  final DateTime? publishedAt;
  final String? coverUrl;
}
