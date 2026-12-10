import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../discover/discover.dart';
import '../domain/models/church.dart';

final churchRepositoryProvider = Provider<ChurchRepository>(
  (ref) => ChurchRepository(ref.watch(apiClientProvider)),
);

final churchesProvider = FutureProvider<List<Church>>(
  (ref) => ref.watch(churchRepositoryProvider).fetchChurches(),
);

final churchesByDistrictProvider = FutureProvider.autoDispose
    .family<List<Church>, String>(
      (ref, districtId) => ref
          .watch(churchRepositoryProvider)
          .fetchChurches(districtId: districtId),
    );

final churchProvider = FutureProvider.autoDispose.family<Church, String>(
  (ref, id) => ref.watch(churchRepositoryProvider).fetchChurch(id),
);

class ChurchRepository {
  ChurchRepository(this._api);

  final ApiClient _api;

  /// Tout l'annuaire, page par page : la recherche se fait ensuite sur le
  /// telephone, instantanement.
  Future<List<Church>> fetchChurches({String? districtId}) async {
    final churches = <Church>[];
    var page = 1;
    var lastPage = 1;
    do {
      final response = await _api.get(
        '/churches',
        query: {'per_page': '100', 'page': '$page', 'district_id': ?districtId},
      );
      churches.addAll(response.items.map(churchFromJson));
      lastPage = response.lastPage;
      page++;
    } while (page <= lastPage && page <= 20);
    churches.sort((a, b) => a.name.compareTo(b.name));
    return churches;
  }

  Future<Church> fetchChurch(String id) async {
    final response = await _api.get('/churches/${Uri.encodeComponent(id)}');
    final json = response.object;
    if (json == null) throw const ApiException('Église introuvable');
    return churchFromJson(json);
  }
}

Church churchFromJson(Map<String, dynamic> json) {
  final social = readMap(json, 'social');
  String? link(String key) =>
      readString(json, ['${key}_url']) ?? readString(social, [key]);

  return Church(
    id: readString(json, ['id', 'slug']) ?? '',
    name: readString(json, ['name']) ?? 'Église',
    districtName:
        readString(readMap(json, 'district'), ['name']) ??
        readString(json, ['district_name']),
    commune: readString(json, ['commune', 'city']),
    quartier: readString(json, ['quartier']),
    address: readString(json, ['address']),
    pastorName: readString(json, ['pastor_name']),
    pastorPhotoUrl: readMediaUrl(json, ['pastor_photo']),
    pastorPhotoThumbUrl: readMediaThumbUrl(json, ['pastor_photo']),
    assistantPastorName: readString(json, ['assistant_pastor_name']),
    assistantPastorPhotoUrl: readMediaUrl(json, ['assistant_pastor_photo']),
    assistantPastorPhotoThumbUrl: readMediaThumbUrl(json, [
      'assistant_pastor_photo',
    ]),
    phone: readString(json, ['secretariat_phone', 'phone']),
    whatsapp: readString(json, ['official_whatsapp']),
    email: readString(json, ['official_email']),
    latitude: readDouble(json, 'latitude'),
    longitude: readDouble(json, 'longitude'),
    schedule: _schedule(json),
    description: readText(json, ['description']),
    imageUrl: readMediaUrl(json, ['image']),
    links: {
      for (final key in const [
        'facebook',
        'youtube',
        'instagram',
        'tiktok',
        'website',
      ])
        key: ?link(key),
    },
    donationUrl: readString(json, ['donation_url']),
    leaders: readList(json, 'leaders').map(leaderFromJson).nonNulls.toList(),
    isRevappPilot: json['is_revapp_pilot'] == true,
    showPolls: json['show_polls'] == true,
    showCourses: json['show_courses'] == true,
  );
}

/// `service_times` peut etre un texte ou une liste ; sinon le culte principal.
String? _schedule(Map<String, dynamic> json) {
  final times = json['service_times'];
  if (times is String && times.trim().isNotEmpty) return times.trim();
  if (times is List) {
    final lines = [
      for (final entry in times)
        if (entry is String)
          entry.trim()
        else if (entry is Map<String, dynamic>)
          [
            readString(entry, ['day', 'label', 'name']),
            readString(entry, ['time', 'start', 'start_time']),
          ].whereType<String>().join(' · '),
    ].where((line) => line.isNotEmpty).toList();
    if (lines.isNotEmpty) return lines.join('\n');
  }
  final main = [
    readString(json, ['main_service_day']),
    readString(json, ['main_service_time']),
  ].whereType<String>();
  return main.isEmpty ? null : main.join(' · ');
}
