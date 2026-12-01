import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatting/formatters.dart';
import '../../core/network/api_client.dart';
import '../../core/network/json.dart';
import '../../core/network/paged.dart';

class Meditation {
  const Meditation({
    required this.id,
    required this.title,
    this.author,
    this.scriptureReference,
    this.publicationDate,
    this.imageUrl,
    this.excerpt,
    this.content,
  });

  final String id;
  final String title;
  final String? author;
  final String? scriptureReference;
  final DateTime? publicationDate;
  final String? imageUrl;
  final String? excerpt;

  /// HTML nettoye ; absent des listes et de `/home`.
  final String? content;

  /// « Jean 3:16 · Pasteur X » avec les seules valeurs connues.
  String? get byline => joinNonEmpty([scriptureReference, author], ' · ');

  String get shareText => [
    title,
    ?scriptureReference,
    if (excerpt != null) '\n${stripMarkdownBold(excerpt!)}',
  ].join('\n');
}

Meditation? meditationFromJson(Map<String, dynamic>? json) {
  if (json == null) return null;
  final id = readString(json, ['id']);
  final title = readString(json, ['title']);
  if (id == null || title == null) return null;
  return Meditation(
    id: id,
    title: title,
    author: readString(json, ['author']),
    scriptureReference: readString(json, ['scripture_reference']),
    publicationDate: readDate(json, ['publication_date']),
    imageUrl: readMediaUrl(json, ['image']),
    excerpt: readText(json, ['excerpt']),
    content: readString(json, ['content']),
  );
}

final meditationsProvider =
    AsyncNotifierProvider<MeditationsNotifier, PagedList<Meditation>>(
      MeditationsNotifier.new,
    );

class MeditationsNotifier extends PagedNotifier<Meditation> {
  @override
  String get path => '/meditations';

  @override
  Meditation parse(Map<String, dynamic> json) => meditationFromJson(json)!;
}

final meditationProvider = FutureProvider.autoDispose
    .family<Meditation, String>((ref, id) async {
      final response = await ref
          .watch(apiClientProvider)
          .get('/meditations/${Uri.encodeComponent(id)}');
      final meditation = meditationFromJson(response.object);
      if (meditation == null) {
        throw const ApiException('Méditation introuvable', statusCode: 404);
      }
      return meditation;
    });
