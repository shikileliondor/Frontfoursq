import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_edition.dart';
import '../../meditation/meditation.dart';
import '../../discover/discover.dart';
import '../../daily_verse/daily_verse.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../events/data/event_repository.dart';
import '../../events/domain/models/event.dart';
import '../../news/data/news_repository.dart';
import '../../membership/presentation/membership_provider.dart';
import '../../polls/polls.dart';
import '../domain/models/home_snapshot.dart';

final homeRepositoryProvider = Provider<HomeRepository>(
  (ref) => HomeRepository(ref.watch(apiClientProvider)),
);

final homeProvider = FutureProvider<HomeSnapshot>(
  (ref) => ref
      .watch(homeRepositoryProvider)
      .fetchHome(ref.watch(membershipProvider).churchId),
);

class HomeRepository {
  HomeRepository(this._api);

  final ApiClient _api;

  Future<HomeSnapshot> fetchHome([String? churchId]) async {
    final data = (await _api.get(
      '/home',
      query: {'for_church_id': ?churchId},
    )).object;
    return homeSnapshotFromJson(data);
  }
}

/// Lit la reponse de `GET /home`.
HomeSnapshot homeSnapshotFromJson(Map<String, dynamic>? data) {
  final featured = readList(data, 'featured_news').map(newsArticleFromJson);
  final latest = readList(data, 'latest_news').map(newsArticleFromJson);

  final featuredEvent = readMap(data, 'featured_event');
  final events = [
    if (featuredEvent != null) eventFromJson(featuredEvent),
    ...readList(data, 'upcoming_events').map(eventFromJson),
  ];
  final seen = <String>{};
  final activePoll = readMap(data, 'active_poll');

  return HomeSnapshot(
    headlines: (featured.isNotEmpty ? featured : latest.take(3)).toList(),
    latestNews: latest.toList(),
    upcomingEvents: upcomingEvents(
      events.where((e) => seen.add(e.id)).toList(),
    ).where((e) => e.timing != EventTiming.past).toList(),
    dailyVerse: dailyVerseFromJson(readMap(data, 'daily_verse')),
    dailyMeditation: meditationFromJson(readMap(data, 'daily_meditation')),
    socialLinks: socialLinksFromJson(readMap(data, 'social_links')),
    donationUrl: readString(data, ['donation_url']),
    activePoll: activePoll == null ? null : Poll.fromJson(activePoll),
    banners: readList(data, 'banners').map(homeBannerFromJson).nonNulls.toList(),
    launchChurch: launchChurchFromJson(readMap(data, 'launch_church')),
  );
}

/// Une banniere ; `null` sans id ni titre.
HomeBanner? homeBannerFromJson(Map<String, dynamic> json) {
  final id = readString(json, ['id']);
  final title = readString(json, ['title']);
  if (id == null || title == null) return null;
  return HomeBanner(
    id: id,
    title: title,
    subtitle: readString(json, ['subtitle']),
    buttonText: readString(json, ['button_text']),
    imageUrl: readMediaUrl(json, ['media', 'image']),
    linkType: (readString(json, ['link_type']) ?? 'NONE').toUpperCase(),
    newsId: readString(json, ['news_id']),
    eventId: readString(json, ['event_id']),
    churchId: readString(json, ['church_id']),
    externalUrl: readString(json, ['external_url']),
  );
}

/// L'eglise suggeree au premier lancement (`launch_church`).
LockedChurch? launchChurchFromJson(Map<String, dynamic>? json) {
  final id = readString(json, ['id']);
  final name = readString(json, ['name']);
  final districtId = readString(json, ['district_id']);
  if (id == null || name == null || districtId == null) return null;
  return LockedChurch(
    id: id,
    name: name,
    districtId: districtId,
    districtName: readString(readMap(json, 'district'), ['name']) ?? 'District',
  );
}

/// Liens des reseaux nationaux, lus dans `/home`.
/// Lien « Faire un don » lu dans `/home` ; `null` : aucun bouton.
final donationUrlProvider = Provider<String?>(
  (ref) => ref.watch(homeProvider).value?.donationUrl,
);

final socialLinksProvider = Provider<SocialLinks>(
  (ref) => ref.watch(homeProvider).value?.socialLinks ?? const SocialLinks(),
);
