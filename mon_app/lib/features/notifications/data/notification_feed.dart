import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../onboarding/presentation/providers/onboarding_providers.dart';
import '../../membership/presentation/membership_provider.dart';

/// Une notification deja envoyee, telle que `GET /notifications` la liste.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    this.body,
    this.type,
    this.newsId,
    this.eventId,
    this.dailyVerseId,
    this.meditationId,
    this.sentAt,
  });

  final String id;
  final String title;
  final String? body;

  /// `GENERAL`, `ALERT`, `NEWS`, `EVENT`…
  final String? type;
  final String? newsId;
  final String? eventId;
  final String? dailyVerseId;
  final String? meditationId;
  final DateTime? sentAt;
}

final notificationsProvider = FutureProvider<List<AppNotification>>((
  ref,
) async {
  final churchId = ref.watch(membershipProvider).churchId;
  final response = await ref
      .watch(apiClientProvider)
      .get(
        '/notifications',
        query: {'per_page': '50', 'for_church_id': ?churchId},
      );
  return response.items.map(notificationFromJson).toList()..sort((a, b) {
    final x = a.sentAt, y = b.sentAt;
    if (x == null || y == null) return x == null ? 1 : -1;
    return y.compareTo(x);
  });
});

AppNotification notificationFromJson(Map<String, dynamic> json) {
  return AppNotification(
    id: readString(json, ['id']) ?? '',
    title: readString(json, ['title']) ?? 'Notification',
    body: readText(json, ['body', 'message']),
    type: readString(json, ['type'])?.toUpperCase(),
    newsId: readString(json, ['news_id', 'news_slug']),
    eventId: readString(json, ['event_id', 'event_slug']),
    dailyVerseId: readString(json, ['daily_verse_id']),
    meditationId: readString(json, ['daily_meditation_id']),
    sentAt: readDate(json, ['sent_at', 'created_at']),
  );
}

/// Date de la derniere visite de la page Notifications : ce qui est arrive
/// apres est « non lu ».
final notificationsSeenProvider =
    NotifierProvider<NotificationsSeen, DateTime?>(NotificationsSeen.new);

class NotificationsSeen extends Notifier<DateTime?> {
  static const _key = 'notifications_last_seen';

  @override
  DateTime? build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_key);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  void markSeen() {
    final now = DateTime.now();
    state = now;
    ref.read(sharedPreferencesProvider).setString(_key, now.toIso8601String());
  }
}

/// Nombre de notifications arrivees depuis la derniere visite.
final unreadNotificationsProvider = Provider<int>((ref) {
  final notifications = ref.watch(notificationsProvider).value ?? const [];
  final seen = ref.watch(notificationsSeenProvider);
  return notifications
      .where((n) => seen == null || (n.sentAt?.isAfter(seen) ?? false))
      .length;
});
