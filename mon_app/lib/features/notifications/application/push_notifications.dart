import '../../../core/config/app_edition.dart';
import '../../../core/config/app_version.dart';
import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/router.dart';
import '../../../app/routes.dart';
import '../../../core/network/api_config.dart';
import '../../../firebase_options.dart';
import '../../events/data/event_repository.dart';
import '../../home/data/home_repository.dart';
import '../../news/data/news_repository.dart';
import '../../polls/polls.dart';
import '../data/device_registration_api_client.dart';
import '../data/firebase_push_messaging_client.dart';
import '../data/notification_feed.dart';
import 'notification_registration_service.dart';

/// Page ouverte au toucher d'une notification : son contenu, sinon la
/// cloche (type inconnu, `GENERAL`, identifiant absent). Un contenu retire
/// entre-temps (404) affiche « Ce contenu n'est plus disponible. ».
String notificationTapRoute(Map<String, dynamic> data) =>
    routeForNotification(data) ?? AppRoutes.notifications;

/// Ce qu'une notification rend perime : la cloche, l'accueil et la liste
/// de son type. Le reste de l'app n'est pas recharge.
List<ProviderOrFamily> providersToRefresh(Map<String, dynamic> data) => [
  notificationsProvider,
  homeProvider,
  ...switch (data['type']?.toString().toLowerCase()) {
    'news' => [newsListProvider, churchNewsProvider],
    'event' => [eventsProvider, churchEventsProvider, annualCalendarProvider],
    'poll' => [pollsProvider],
    _ => const <ProviderOrFamily>[],
  },
];

/// Page a ouvrir pour une notification (`data` FCM ou historique).
/// `null` : rester sur l'accueil.
String? routeForNotification(Map<String, dynamic> data) {
  String? id(List<String> keys) {
    for (final key in keys) {
      final value = data[key]?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  return switch (data['type']?.toString().toLowerCase()) {
    'news' => switch (id(['news_id', 'id'])) {
      final newsId? => AppRoutes.article(newsId),
      null => null,
    },
    'event' => switch (id(['event_id', 'id'])) {
      final eventId? => AppRoutes.event(eventId),
      null => null,
    },
    'poll' => switch (id(['poll_id', 'id'])) {
      final pollId? => AppRoutes.poll(pollId),
      null => AppRoutes.polls,
    },
    'daily_verse' => AppRoutes.verses,
    'daily_meditation' => switch (id(['daily_meditation_id'])) {
      final meditationId? => AppRoutes.meditation(meditationId),
      null => AppRoutes.meditations,
    },
    _ => null,
  };
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

/// Notifications push : affichage au premier plan, clics, enregistrement.
abstract final class PushNotifications {
  static const _channel = AndroidNotificationChannel(
    'foursquare_ci_alerts',
    'Alertes ${AppEdition.name}',
    description: 'Actualités, événements et contenus de ${AppEdition.name}',
    importance: Importance.high,
  );

  static final _local = FlutterLocalNotificationsPlugin();

  /// Clic recu avant que l'app ne soit affichee (app fermee).
  static Map<String, dynamic>? _pendingTap;

  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static String get platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  static Future<void> initialize() async {
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/launcher_icon'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (response) =>
          _onTap(_decodePayload(response.payload)),
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    FirebaseMessaging.onMessage.listen((m) {
      _refresh(m.data);
      unawaited(_showForeground(m));
    });
    FirebaseMessaging.onMessageOpenedApp.listen((m) {
      _refresh(m.data);
      _onTap(m.data);
    });
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _onTap(initial.data);
  }

  /// Enregistre l'appareil, seulement apres l'accord donne dans l'app.
  static void startRegistrationIfAllowed(SharedPreferences preferences) {
    if (!isSupported || preferences.getBool('privacy_push_consent') != true) {
      return;
    }
    unawaited(() async {
      try {
        await NotificationRegistrationService(
          messaging: FirebasePushMessagingClient(),
          devices: DeviceRegistrationApiClient(),
          platform: platform,
          appVersion: await currentAppVersion(),
          churchId: preferences.getString('membership_church_id'),
        ).start();
        if (kDebugMode) {
          // Utile pour viser ce telephone : php artisan fcm:test --token=...
          debugPrint('API_BASE_URL : ${ApiConfig.baseUrl}');
          debugPrint(
            'FCM token    : ${await FirebaseMessaging.instance.getToken()}',
          );
        }
      } catch (_) {
        // Les services natifs ne doivent jamais empecher l'app de s'ouvrir.
      }
    }());
  }

  /// A appeler une fois la premiere image affichee.
  static void openPendingTap() {
    final pending = _pendingTap;
    _pendingTap = null;
    if (pending != null) _onTap(pending);
  }

  static void _onTap(Map<String, dynamic> data) {
    final context = rootNavigatorKey.currentContext;
    if (context == null) {
      _pendingTap = data;
      return;
    }
    context.push(notificationTapRoute(data));
  }

  /// Recharge ce que la notification concerne, si l'app est affichee.
  static void _refresh(Map<String, dynamic> data) {
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;
    final container = ProviderScope.containerOf(context, listen: false);
    for (final provider in providersToRefresh(data)) {
      container.invalidate(provider);
    }
  }

  static Map<String, dynamic> _decodePayload(String? payload) {
    if (payload == null || payload.isEmpty) return const {};
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // Une charge illisible fait seulement perdre la destination.
    }
    return const {};
  }

  static Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    // iOS affiche deja la banniere (options de premier plan ci-dessus).
    if (notification == null || defaultTargetPlatform == TargetPlatform.iOS) {
      return;
    }
    await _local.show(
      // La meme notification recue deux fois remplace sa banniere.
      id:
          (message.data['notification_id'] ?? message.messageId ?? notification)
              .hashCode &
          0x7fffffff,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }
}
