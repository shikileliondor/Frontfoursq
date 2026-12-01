import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/device_registration_api_client.dart';
import '../data/firebase_push_messaging_client.dart';
import 'notification_registration_service.dart';

Future<void> syncNotificationMembership(String? churchId) async {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return;
  }
  try {
    final service = NotificationRegistrationService(
      messaging: FirebasePushMessagingClient(),
      devices: DeviceRegistrationApiClient(),
      platform: defaultTargetPlatform == TargetPlatform.android
          ? 'android'
          : 'ios',
      churchId: churchId,
    );
    await service.start();
    unawaited(service.dispose());
  } catch (error) {
    // Les services natifs ne doivent jamais bloquer le changement d'eglise.
    debugPrint('[Push] Rattachement non synchronise : $error');
  }
}
