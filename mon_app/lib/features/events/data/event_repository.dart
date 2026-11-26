import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/scope.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../domain/models/event.dart';
import '../../membership/presentation/membership_provider.dart';

final eventRepositoryProvider = Provider<EventRepository>(
  (ref) => EventRepository(ref.watch(apiClientProvider)),
);

final eventsProvider = FutureProvider<List<Event>>(
  (ref) => ref
      .watch(eventRepositoryProvider)
      .fetchEvents(ref.watch(membershipProvider).churchId),
);

final eventProvider = FutureProvider.autoDispose.family<Event, String>(
  (ref, id) => ref.watch(eventRepositoryProvider).fetchEvent(id),
);

final churchEventsProvider = FutureProvider.autoDispose
    .family<List<Event>, String>(
      (ref, churchId) =>
          ref.watch(eventRepositoryProvider).fetchEventsForChurch(churchId),
    );

/// En cours puis a venir, du plus proche au plus lointain.
List<Event> upcomingEvents(List<Event> events) =>
    events.where((e) => e.timing != EventTiming.past).toList()
      ..sort((a, b) => _compare(a.startAt, b.startAt));

/// Du plus recent au plus ancien.
List<Event> pastEvents(List<Event> events) =>
    events.where((e) => e.timing == EventTiming.past).toList()
      ..sort((a, b) => _compare(b.startAt, a.startAt));

int _compare(DateTime? a, DateTime? b) {
  if (a == null || b == null) return a == null ? 1 : -1;
  return a.compareTo(b);
}

class EventRepository {
  EventRepository(this._api);

  final ApiClient _api;

  Future<List<Event>> fetchEvents([String? churchId]) async {
    final response = await _api.get(
      '/events',
      query: {
        'per_page': '100',
        if (churchId != null)
          'for_church_id': churchId
        else
          'scope': 'NATIONAL',
      },
    );
    return response.items.map(eventFromJson).toList();
  }

  Future<Event> fetchEvent(String id) async {
    final response = await _api.get('/events/${Uri.encodeComponent(id)}');
    final json = response.object;
    if (json == null) throw const ApiException('Événement introuvable');
    return eventFromJson(json);
  }

  Future<List<Event>> fetchEventsForChurch(String churchId) async {
    final response = await _api.get(
      '/events',
      query: {'per_page': '20', 'church_id': churchId},
    );
    return response.items.map(eventFromJson).toList();
  }
}

Event eventFromJson(Map<String, dynamic> json) {
  final startAt = readDate(json, ['start_at', 'date']);
  final endAt = readDate(json, ['end_at']);
  return Event(
    id: readString(json, ['id', 'slug']) ?? '',
    title: readString(json, ['title']) ?? 'Événement',
    description: readText(json, ['description']),
    scope: Scope.fromApi(
      json['scope_type'] ?? readMap(json, 'source')?['scope'],
    ),
    organizer: readString(json, ['organizer_name']),
    startAt: startAt,
    endAt: endAt,
    timing: _timing(readString(json, ['time_status']), startAt, endAt),
    venueName: readString(json, ['venue_name', 'location']),
    address: readString(json, ['address']),
    commune: readString(json, ['commune', 'city']),
    latitude: readDouble(json, 'latitude'),
    longitude: readDouble(json, 'longitude'),
    contactPhone: readString(json, ['contact_phone']),
    whatsapp: readString(json, ['official_whatsapp']),
    coverUrl: readMediaUrl(json, ['cover', 'image']),
  );
}

EventTiming _timing(String? status, DateTime? start, DateTime? end) {
  switch (status?.toUpperCase()) {
    case 'PAST':
      return EventTiming.past;
    case 'ONGOING':
      return EventTiming.ongoing;
    case 'UPCOMING':
      return EventTiming.upcoming;
  }
  final now = DateTime.now();
  final finish = end ?? start;
  if (finish != null && finish.isBefore(now)) return EventTiming.past;
  if (start != null && start.isBefore(now)) return EventTiming.ongoing;
  return EventTiming.upcoming;
}
