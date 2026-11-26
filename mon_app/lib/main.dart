import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/router.dart';
import 'app/routes.dart';
import 'core/network/api_config.dart';
import 'features/notifications/application/notification_registration_service.dart';
import 'features/notifications/data/device_registration_api_client.dart';
import 'features/notifications/data/firebase_push_messaging_client.dart';
import 'features/onboarding/presentation/providers/onboarding_providers.dart';
import 'firebase_options.dart';

const _notificationChannel = AndroidNotificationChannel(
  'orientemoi_alerts',
  'Alertes Oriente Moi',
  description: 'Notifications importantes',
  importance: Importance.high,
);

final _localNotifications = FlutterLocalNotificationsPlugin();
Map<String, dynamic>? _pendingNotificationData;

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await _initializeLocalNotifications();
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  FirebaseMessaging.onMessage.listen(handleForegroundMessage);
  FirebaseMessaging.onMessageOpenedApp.listen(handleNotificationOpenedApp);
  final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
  if (initialMessage != null) {
    handleNotificationOpenedApp(initialMessage);
  }

  final preferences = await SharedPreferences.getInstance();
  // Seulement apres l'accord donne dans l'app (question posee une fois).
  if (_canRegisterPushNotifications &&
      preferences.getBool('privacy_push_consent') == true) {
    unawaited(
      _startNotificationRegistration(
        churchId: preferences.getString('membership_church_id'),
      ),
    );
  }

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      child: const FoursquareApp(),
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final pending = _pendingNotificationData;
    if (pending != null) {
      _pendingNotificationData = null;
      _onNotificationTap(pending);
    }
  });
}

void handleForegroundMessage(RemoteMessage message) {
  unawaited(_showForegroundNotification(message));
}

void handleNotificationOpenedApp(RemoteMessage message) {
  _onNotificationTap(message.data, messageId: message.messageId);
}

Future<void> _initializeLocalNotifications() async {
  const initializationSettings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/launcher_icon'),
    iOS: DarwinInitializationSettings(),
  );

  await _localNotifications.initialize(
    settings: initializationSettings,
    onDidReceiveNotificationResponse: (response) {
      _handleLocalNotificationTap(response.payload);
    },
  );
  await _localNotifications
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(_notificationChannel);
  await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
    alert: true,
    badge: true,
    sound: true,
  );
}

Future<void> _showForegroundNotification(RemoteMessage message) async {
  final notification = message.notification;
  if (notification == null) {
    return;
  }

  await _localNotifications.show(
    id: notification.hashCode,
    title: notification.title,
    body: notification.body,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        _notificationChannel.id,
        _notificationChannel.name,
        channelDescription: _notificationChannel.description,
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

void _handleLocalNotificationTap(String? payload) {
  if (payload == null || payload.isEmpty) {
    _onNotificationTap(const <String, dynamic>{});
    return;
  }

  try {
    final decoded = jsonDecode(payload);
    if (decoded is Map<String, dynamic>) {
      _onNotificationTap(decoded);
      return;
    }
  } catch (_) {
    // A malformed local payload should only lose navigation context.
  }

  _onNotificationTap(<String, dynamic>{'payload': payload});
}

void _onNotificationTap(Map<String, dynamic> data, {String? messageId}) {
  debugPrint(
    '[FCM] Notification ouverte: ${messageId ?? data['notification_id'] ?? 'locale'}',
  );
  debugPrint('[FCM] Donnees notification: $data');

  final type = data['type']?.toString().toLowerCase();
  final context = rootNavigatorKey.currentContext;
  if (context == null) {
    _pendingNotificationData = data;
    return;
  }
  switch (type) {
    case 'alert':
    case 'general':
      debugPrint('[FCM] Navigation cible: accueil');
      break;
    case 'news':
      final newsId = data['news_id']?.toString() ?? data['id']?.toString();
      if (newsId != null && newsId.isNotEmpty) {
        context.push(AppRoutes.article(newsId));
      }
      debugPrint(
        '[FCM] Navigation cible: actualite ${data['news_id'] ?? data['id'] ?? ''}',
      );
      break;
    case 'event':
      final eventId = data['event_id']?.toString() ?? data['id']?.toString();
      if (eventId != null && eventId.isNotEmpty) {
        context.push(AppRoutes.event(eventId));
      }
      debugPrint(
        '[FCM] Navigation cible: evenement ${data['event_id'] ?? data['id'] ?? ''}',
      );
      break;
    case 'school':
      debugPrint('[FCM] Navigation cible: ecole ${data['id'] ?? ''}');
      break;
    case 'internship':
      debugPrint('[FCM] Navigation cible: stage ${data['id'] ?? ''}');
      break;
    default:
      debugPrint('[FCM] Navigation cible: accueil');
  }
}

Future<void> _startNotificationRegistration({String? churchId}) async {
  try {
    final service = NotificationRegistrationService(
      messaging: FirebasePushMessagingClient(),
      devices: DeviceRegistrationApiClient(),
      platform: _currentDevicePlatform,
      churchId: churchId,
    );

    await service.start();
    await _logPushDiagnostics();
  } catch (_) {
    // Push setup depends on native services and should never prevent the app from opening.
  }
}

/// Le token n'apparait nulle part dans l'interface. Sans lui, impossible de
/// viser ce telephone depuis le serveur (`php artisan fcm:test --token=...`).
Future<void> _logPushDiagnostics() async {
  if (!kDebugMode) {
    return;
  }

  debugPrint('API_BASE_URL : ${ApiConfig.baseUrl}');
  debugPrint('FCM token    : ${await FirebaseMessaging.instance.getToken()}');
}

bool get _canRegisterPushNotifications {
  return !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
}

String get _currentDevicePlatform {
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    TargetPlatform.macOS => 'macos',
    TargetPlatform.windows => 'windows',
    TargetPlatform.linux => 'linux',
    TargetPlatform.fuchsia => 'fuchsia',
  };
}
