import 'dart:async';
import 'dart:math';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_edition.dart';
import '../../../core/config/app_version.dart';
import '../../../core/network/api_client.dart';
import '../../notifications/application/notification_registration_service.dart';
import '../../notifications/data/device_registration_api_client.dart';
import '../../onboarding/presentation/providers/onboarding_providers.dart';

/// Version de la politique de confidentialite publiee : la date « Version en
/// vigueur » affichee en tete de `/privacy`. A changer avec le texte.
const privacyPolicyVersion = '2026-11-27';

enum ConsentPurpose {
  churchPersonalization('CHURCH_PERSONALIZATION'),
  pushNotifications('PUSH_NOTIFICATIONS'),
  eventChurchAssociation('EVENT_CHURCH_ASSOCIATION');

  const ConsentPurpose(this.apiValue);

  final String apiValue;
}

enum DataRequestType {
  access('ACCESS', 'Accéder à mes données'),
  rectification('RECTIFICATION', 'Corriger mes données'),
  deletion('DELETION', 'Supprimer mes données'),
  opposition('OPPOSITION', "M'opposer à leur utilisation"),
  portability('PORTABILITY', 'Récupérer mes données');

  const DataRequestType(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// Erreur d'une demande : `fields` porte les messages de validation (422).
class PrivacyRequestException implements Exception {
  const PrivacyRequestException(this.message, {this.fields = const {}});

  final String message;
  final Map<String, String> fields;
}

final privacyRepositoryProvider = Provider<PrivacyRepository>(
  (ref) => PrivacyRepository(ref),
);

/// Etat du consentement aux notifications : `null` tant que la question
/// n'a pas ete posee.
final pushConsentProvider = NotifierProvider<PushConsent, bool?>(
  PushConsent.new,
);

class PushConsent extends Notifier<bool?> {
  static const key = 'privacy_push_consent';

  @override
  bool? build() => ref.watch(sharedPreferencesProvider).getBool(key);

  Future<void> set(bool granted) async {
    await ref.read(sharedPreferencesProvider).setBool(key, granted);
    state = granted;
  }
}

class PrivacyRepository {
  PrivacyRepository(this._ref);

  static const _subjectKey = 'privacy_subject_id';
  static const _churchKey = 'membership_church_id';

  final Ref _ref;
  ApiClient get _api => _ref.read(apiClientProvider);

  /// Identifiant de cette installation, cree une seule fois.
  String get subjectId {
    final preferences = _ref.read(sharedPreferencesProvider);
    final existing = preferences.getString(_subjectKey);
    if (existing != null) return existing;
    final created = uuidV4();
    preferences.setString(_subjectKey, created);
    return created;
  }

  /// Accord (`granted`) ou retrait. Un meme `action_id` est rejoue en cas
  /// d'echec reseau : le serveur ne cree pas de doublon.
  Future<void> recordConsent(
    ConsentPurpose purpose, {
    required bool granted,
    String? churchId,
    String? eventId,
  }) async {
    final body = {
      'action_id': uuidV4(),
      'subject_id': subjectId,
      'purpose': purpose.apiValue,
      'policy_version': privacyPolicyVersion,
      'platform': _platform,
      'church_id': churchId,
      'event_id': eventId,
    };
    final path = granted
        ? '/privacy/consents'
        : '/privacy/consents/withdrawals';
    for (var attempt = 1; ; attempt++) {
      try {
        await _api.post(path, body);
        return;
      } on ApiException catch (error) {
        final status = error.statusCode;
        final retryable = status == null || status >= 500;
        if (!retryable || attempt == 3) rethrow;
        await Future<void>.delayed(Duration(seconds: attempt * 2));
      }
    }
  }

  /// Met a jour l'appareil cote serveur : eglise et notifications.
  Future<void> syncDevice() async {
    if (_platform == 'web') return;
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null || token.isEmpty) return;
    await DeviceRegistrationApiClient(api: _api).registerDevice(
      DeviceRegistration(
        fcmToken: token,
        platform: _platform,
        churchId: deviceChurchId,
        notificationsEnabled: _ref.read(pushConsentProvider) ?? false,
        appVersion: await currentAppVersion(),
      ),
    );
  }

  /// Eglise declaree avec l'appareil (`church_id` de `POST /devices`).
  ///
  /// Edition REVAPP, sans rattachement : l'eglise de l'app, seulement si les
  /// notifications sont acceptees (le serveur en a besoin pour les cibler) ;
  /// `null` sinon, ce qui detache l'appareil. Ailleurs : l'eglise choisie.
  @visibleForTesting
  String? get deviceChurchId {
    if (_ref.read(lockedChurchProvider) case final church?) {
      return _ref.read(pushConsentProvider) == true ? church.id : null;
    }
    return _ref.read(sharedPreferencesProvider).getString(_churchKey);
  }

  /// Changement d'eglise : retrait de l'ancien accord, nouvel accord, puis
  /// mise a jour de l'appareil. Ne bloque jamais l'app en cas d'echec.
  Future<void> onChurchChanged({String? previous, String? next}) async {
    try {
      if (previous != null && previous != next) {
        await recordConsent(
          ConsentPurpose.churchPersonalization,
          granted: false,
          churchId: previous,
        );
      }
      if (next != null && next != previous) {
        await recordConsent(
          ConsentPurpose.churchPersonalization,
          granted: true,
          churchId: next,
        );
      }
      await syncDevice();
    } catch (error) {
      debugPrint('[Privacy] Rattachement non transmis : $error');
    }
  }

  /// Reponse a la question des notifications (ou bascule dans Parametres).
  Future<void> setPushNotifications(bool enabled) async {
    final wasEnabled = _ref.read(pushConsentProvider) ?? false;
    await _ref.read(pushConsentProvider.notifier).set(enabled);
    try {
      if (enabled != wasEnabled) {
        await recordConsent(ConsentPurpose.pushNotifications, granted: enabled);
        // Edition REVAPP : accepter les notifications associe l'appareil a
        // l'eglise de l'app. Cet accord-la est enregistre (ou retire) avec.
        if (_ref.read(lockedChurchProvider) case final church?) {
          await recordConsent(
            ConsentPurpose.churchPersonalization,
            granted: enabled,
            churchId: church.id,
          );
        }
      }
      await syncDevice();
    } catch (error) {
      debugPrint('[Privacy] Notifications non transmises : $error');
    }
  }

  /// Renvoie la reference `DCP-...` a faire conserver par l'utilisateur.
  Future<String> submitDataRequest({
    required DataRequestType type,
    required String fullName,
    String? phone,
    String? email,
    String? details,
    String? eventId,
  }) async {
    final Object? data;
    try {
      data = (await _api.post('/privacy/data-requests', {
        'type': type.apiValue,
        'full_name': fullName,
        'phone': phone,
        'email': email,
        'event_id': eventId,
        'details': details,
        'privacy_notice_version': privacyPolicyVersion,
      })).data;
    } on ApiException catch (error) {
      throw _toPrivacyError(error);
    }
    final reference = switch (data) {
      {'reference': final String value} => value,
      final Map<String, dynamic> map =>
        map.values.whereType<String>().firstWhere(
          (v) => v.startsWith('DCP-'),
          orElse: () => '',
        ),
      _ => '',
    };
    if (reference.isEmpty) {
      throw const PrivacyRequestException('Réponse inattendue du serveur.');
    }
    return reference;
  }

  static PrivacyRequestException _toPrivacyError(ApiException error) {
    return switch (error.statusCode) {
      422 => PrivacyRequestException(
        'Vérifiez les champs indiqués.',
        fields: error.fields,
      ),
      429 => const PrivacyRequestException(
        'Trop de demandes. Réessayez plus tard.',
      ),
      null => PrivacyRequestException(error.userMessage),
      _ => const PrivacyRequestException(
        'Le service est indisponible. Réessayez plus tard.',
      ),
    };
  }

  String get _platform {
    if (kIsWeb) return 'web';
    return defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
  }
}

/// UUID v4 aleatoire, sans dependance.
String uuidV4() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
