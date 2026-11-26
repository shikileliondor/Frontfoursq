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
}
