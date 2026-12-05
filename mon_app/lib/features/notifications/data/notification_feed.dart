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
    this.pollId,
    this.sentAt,
    this.expiresAt,
  });

  final String id;
  final String title;
  final String? body;

  /// `GENERAL`, `NEWS`, `EVENT`, `POLL`, `DAILY_VERSE`, `DAILY_MEDITATION`.
  final String? type;
  final String? newsId;
  final String? eventId;
  final String? dailyVerseId;
  final String? meditationId;
  final String? pollId;
  final DateTime? sentAt;

  /// Apres cette date, la notification quitte l'historique (`null` : jamais).
  final DateTime? expiresAt;

  bool isExpiredAt(DateTime now) => expiresAt?.isBefore(now) ?? false;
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
  // L'API filtre deja ; une copie hors ligne peut contenir des expirees.
  final now = DateTime.now();
  return response.items
      .map(notificationFromJson)
      .where((notification) => !notification.isExpiredAt(now))
      .toList()
    ..sort((a, b) {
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
    pollId: readString(json, ['poll_id']),
    sentAt: readDate(json, ['sent_at', 'created_at']),
    expiresAt: readDate(json, ['expires_at']),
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
