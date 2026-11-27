import '../../../core/network/api_client.dart';
import '../application/notification_registration_service.dart';

/// `POST /devices` : token FCM, eglise et preference de notifications.
class DeviceRegistrationApiClient implements DeviceRegistrationClient {
  DeviceRegistrationApiClient({ApiClient? api}) : _api = api ?? ApiClient();

  final ApiClient _api;

  @override
  Future<void> registerDevice(DeviceRegistration registration) =>
      _api.post('/devices', registration.toJson());
}
