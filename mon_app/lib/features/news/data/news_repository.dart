import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/scope.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../domain/models/news_article.dart';
import '../../membership/presentation/membership_provider.dart';

final newsRepositoryProvider = Provider<NewsRepository>(
  (ref) => NewsRepository(ref.watch(apiClientProvider)),
);

final newsListProvider = FutureProvider<List<NewsArticle>>(
  (ref) => ref
      .watch(newsRepositoryProvider)
      .fetchNews(ref.watch(membershipProvider).churchId),
);

final newsArticleProvider = FutureProvider.autoDispose
    .family<NewsArticle, String>(
      (ref, id) => ref.watch(newsRepositoryProvider).fetchArticle(id),
    );

final churchNewsProvider = FutureProvider.autoDispose
    .family<List<NewsArticle>, String>(
      (ref, churchId) =>
          ref.watch(newsRepositoryProvider).fetchNewsForChurch(churchId),
    );

class NewsRepository {
  NewsRepository(this._api);

  final ApiClient _api;

  Future<List<NewsArticle>> fetchNews([String? churchId]) async {
    final response = await _api.get(
      '/news',
      query: {
        'per_page': '100',
        if (churchId != null)
          'for_church_id': churchId
        else
          'scope': 'NATIONAL',
      },
    );
    return response.items.map(newsArticleFromJson).toList();
  }

  Future<NewsArticle> fetchArticle(String id) async {
    final response = await _api.get('/news/${Uri.encodeComponent(id)}');
    final json = response.object;
    if (json == null) throw const ApiException('Actualité introuvable');
    return newsArticleFromJson(json);
  }

  Future<List<NewsArticle>> fetchNewsForChurch(String churchId) async {
    final response = await _api.get(
      '/news',
      query: {'per_page': '20', 'church_id': churchId},
    );
    return response.items.map(newsArticleFromJson).toList();
  }
}

NewsArticle newsArticleFromJson(Map<String, dynamic> json) {
  final source = readMap(json, 'source');
  return NewsArticle(
    id: readString(json, ['id', 'slug']) ?? '',
    slug: readString(json, ['slug']) ?? '',
    title: readString(json, ['title']) ?? 'Sans titre',
    excerpt: readText(json, ['excerpt', 'summary']),
    content: readText(json, ['content', 'body']),
    scope: Scope.fromApi(json['scope_type'] ?? source?['scope']),
    sourceLabel: readString(source, ['label']),
    publishedAt: readDate(json, ['published_at']),
    coverUrl: readMediaUrl(json, ['cover', 'image']),
  );
}
