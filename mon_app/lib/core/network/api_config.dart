abstract final class ApiConfig {
  /// Surchargeable au build, sans toucher au code :
  /// `flutter run --dart-define=API_BASE_URL=http://192.168.1.12:8000/api/v1`
  ///
  /// La valeur par defaut reste la production : un build sans option pointe
  /// toujours la ou il doit pointer.
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.studiobeyam.net/api/v1',
  );

  /// Origine du site public (pages juridiques), deduite de [baseUrl].
  static String get siteUrl =>
      baseUrl.replaceFirst(RegExp(r'/api/v\d+/?$'), '');
}

/// Pages juridiques publiees par le serveur, sans connexion.
enum LegalPage {
  privacy('/privacy', 'Politique de confidentialité'),
  cookies('/cookies', 'Cookies et stockage local'),
  legal('/legal', 'Mentions légales'),
  terms('/terms', 'Conditions d’utilisation');

  const LegalPage(this.path, this.title);

  final String path;
  final String title;

  String get url => '${ApiConfig.siteUrl}$path';
}
