import 'package:package_info_plus/package_info_plus.dart';

/// Version installee (`version` du pubspec), envoyee avec l'appareil pour
/// que le panel sache quelles versions sont encore en service.
Future<String> currentAppVersion() async {
  try {
    final version = (await PackageInfo.fromPlatform()).version.trim();
    if (version.isNotEmpty) return version;
  } catch (_) {
    // Plateforme sans plugin (tests) : la version reste inconnue.
  }
  return 'inconnue';
}
