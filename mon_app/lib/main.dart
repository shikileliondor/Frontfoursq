import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'features/notifications/application/push_notifications.dart';
import 'features/onboarding/presentation/providers/onboarding_providers.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await PushNotifications.initialize();

  final preferences = await SharedPreferences.getInstance();
  PushNotifications.startRegistrationIfAllowed(preferences);

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      child: const FoursquareApp(),
    ),
  );
  // App ouverte depuis une notification : la navigation attend la 1re image.
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => PushNotifications.openPendingTap(),
  );
}
