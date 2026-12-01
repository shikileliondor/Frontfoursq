import 'package:flutter_riverpod/flutter_riverpod.dart';

/// L'eglise d'une edition pilote : la seule proposee dans l'app.
class LockedChurch {
  const LockedChurch({
    required this.id,
    required this.name,
    required this.districtId,
    required this.districtName,
  });

  final String id;
  final String name;
  final String districtId;
  final String districtName;
}

/// L'edition construite, fixee au build par un fichier de config :
///
/// `flutter build appbundle --dart-define-from-file=config/revapp.json`
///
/// Sans fichier : l'app nationale, toutes les eglises.
abstract final class AppEdition {
  static const _appName = String.fromEnvironment('APP_NAME');
  static const _fullName = String.fromEnvironment('APP_FULL_NAME');
  static const _churchId = String.fromEnvironment('CHURCH_ID');
  static const _churchName = String.fromEnvironment('CHURCH_NAME');
  static const _districtId = String.fromEnvironment('DISTRICT_ID');
  static const _districtName = String.fromEnvironment('DISTRICT_NAME');

  /// Nom court : en-tete, partages, notifications.
  static const name = _appName == '' ? 'Foursquare CI' : _appName;

  /// Nom complet : titre de l'app, ecran de bienvenue.
  static const fullName = _fullName == ''
      ? "Foursquare Côte d'Ivoire"
      : _fullName;

  static const LockedChurch? church = _churchId == ''
      ? null
      : LockedChurch(
          id: _churchId,
          name: _churchName,
          districtId: _districtId,
          districtName: _districtName,
        );
}

/// L'eglise imposee par le build, ou `null` pour l'app nationale.
/// Surchargee dans les tests.
final lockedChurchProvider = Provider<LockedChurch?>((ref) => AppEdition.church);
