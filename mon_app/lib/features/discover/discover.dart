import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/json.dart';

class Leader {
  const Leader({
    required this.name,
    this.position,
    this.description,
    this.photoUrl,
  });

  final String name;
  final String? position;

  /// Courte presentation (equipe pastorale d'une eglise), ou `null`.
  final String? description;
  final String? photoUrl;
}

class DiscoverSection {
  const DiscoverSection({
    required this.key,
    required this.title,
    this.content,
    this.imageUrl,
    this.illustrationUrl,
    this.leaders = const [],
  });

  final String key;
  final String title;

  /// HTML nettoye, ou `null`.
  final String? content;
  final String? imageUrl;
  final String? illustrationUrl;

  /// Seulement pour `national-office`, dans l'ordre recu.
  final List<Leader> leaders;
}

Leader? leaderFromJson(Map<String, dynamic> json) {
  final name = readString(json, ['name']);
  if (name == null || json['is_published'] == false) return null;
  return Leader(
    name: name,
    position: readString(json, ['position']),
    description: readText(json, ['description']),
    photoUrl: readMediaUrl(json, ['photo']),
  );
}

DiscoverSection? discoverSectionFromJson(Map<String, dynamic>? json) {
  if (json == null) return null;
  final key = readString(json, ['key']);
  final title = readString(json, ['title']);
  if (key == null || title == null) return null;
  return DiscoverSection(
    key: key,
    title: title,
    content: readString(json, ['content']),
    imageUrl: readMediaUrl(json, ['image']),
    illustrationUrl: readMediaUrl(json, ['illustration']),
    leaders: readList(json, 'leaders').map(leaderFromJson).nonNulls.toList(),
  );
}

/// Liens nationaux de `/home`. Seuls les liens renseignes sont gardes.
class SocialLinks {
  const SocialLinks({this.facebook, this.tiktok, this.youtube});

  final String? facebook;
  final String? tiktok;
  final String? youtube;

  bool get isEmpty => facebook == null && tiktok == null && youtube == null;
}

SocialLinks socialLinksFromJson(Map<String, dynamic>? json) => SocialLinks(
  facebook: readString(json, ['facebook_url']),
  tiktok: readString(json, ['tiktok_url']),
  youtube: readString(json, ['youtube_url']),
);

final discoverSectionsProvider = FutureProvider<List<DiscoverSection>>((
  ref,
) async {
  final response = await ref.watch(apiClientProvider).get('/discover');
  return response.items.map(discoverSectionFromJson).nonNulls.toList();
});

final discoverSectionProvider = FutureProvider.autoDispose
    .family<DiscoverSection, String>((ref, key) async {
      final response = await ref
          .watch(apiClientProvider)
          .get('/discover/${Uri.encodeComponent(key)}');
      final section = discoverSectionFromJson(response.object);
      if (section == null) {
        throw const ApiException('Rubrique introuvable', statusCode: 404);
      }
      return section;
    });
