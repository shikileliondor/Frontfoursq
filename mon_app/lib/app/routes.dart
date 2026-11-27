abstract final class AppRoutes {
  static const onboarding = '/onboarding';
  static const setupDistrict = '/setup/district';
  static const setupChurch = '/setup/church';
  static const home = '/home';
  static const news = '/news';
  static const events = '/events';
  static const churches = '/churches';
  static const notifications = '/notifications';
  static const directory = '/directory';
  static const settings = '/settings';
  static const dataRequest = '/privacy/data-request';

  static const verses = '/verses';
  static const meditations = '/meditations';
  static const discover = '/discover';
  static String meditation(String id) => '/meditations/$id';
  static String discoverSection(String key) => '/discover/$key';
  static String article(String id) => '/article/$id';
  static String event(String id) => '/event/$id';
  static String church(String id) => '/church/$id';
}
