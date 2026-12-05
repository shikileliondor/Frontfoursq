import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_edition.dart';
import '../../onboarding/presentation/providers/onboarding_providers.dart';
import '../../privacy/data/privacy_repository.dart';
import '../domain/membership.dart';

final membershipProvider = NotifierProvider<MembershipController, Membership>(
  MembershipController.new,
);

class MembershipController extends Notifier<Membership> {
  static const _configuredKey = 'membership_configured';
  static const _changingKey = 'membership_changing';
  static const _districtIdKey = 'membership_district_id';
  static const _districtNameKey = 'membership_district_name';
  static const _churchIdKey = 'membership_church_id';
  static const _churchNameKey = 'membership_church_name';

  @override
  Membership build() {
    // Edition d'une seule eglise (REVAPP) : pas de rattachement. L'app est
    // celle de cette eglise, sans choix ni enregistrement ; elle n'est
    // declaree au serveur que pour les notifications (PrivacyRepository).
    if (ref.watch(lockedChurchProvider) case final church?) {
      return Membership(
        isConfigured: true,
        districtId: church.districtId,
        districtName: church.districtName,
        churchId: church.id,
        churchName: church.name,
      );
    }
    final preferences = ref.watch(sharedPreferencesProvider);
    return Membership(
      isConfigured: preferences.getBool(_configuredKey) ?? false,
      districtId: preferences.getString(_districtIdKey),
      districtName: preferences.getString(_districtNameKey),
      churchId: preferences.getString(_churchIdKey),
      churchName: preferences.getString(_churchNameKey),
    );
  }

  Future<void> selectChurch({
    required String districtId,
    required String districtName,
    required String churchId,
    required String churchName,
  }) async {
    final previous = state.churchId;
    final preferences = ref.read(sharedPreferencesProvider);
    await Future.wait([
      preferences.setBool(_configuredKey, true),
      preferences.remove(_changingKey),
      preferences.setString(_districtIdKey, districtId),
      preferences.setString(_districtNameKey, districtName),
      preferences.setString(_churchIdKey, churchId),
      preferences.setString(_churchNameKey, churchName),
    ]);
    state = Membership(
      isConfigured: true,
      districtId: districtId,
      districtName: districtName,
      churchId: churchId,
      churchName: churchName,
    );
    // Consentement + rattachement de l'appareil, sans bloquer l'ecran.
    unawaited(
      ref
          .read(privacyRepositoryProvider)
          .onChurchChanged(previous: previous, next: churchId),
    );
  }

  Future<void> continueAsVisitor() async {
    final previous = state.churchId;
    final preferences = ref.read(sharedPreferencesProvider);
    await Future.wait([
      preferences.setBool(_configuredKey, true),
      preferences.remove(_changingKey),
      preferences.remove(_districtIdKey),
      preferences.remove(_districtNameKey),
      preferences.remove(_churchIdKey),
      preferences.remove(_churchNameKey),
    ]);
    state = const Membership(isConfigured: true);
    unawaited(
      ref.read(privacyRepositoryProvider).onChurchChanged(previous: previous),
    );
  }

  Future<void> restartSetup() async {
    final preferences = ref.read(sharedPreferencesProvider);
    await Future.wait([
      preferences.setBool(_configuredKey, false),
      preferences.setBool(_changingKey, true),
    ]);
    state = const Membership.initial();
  }

  /// Vrai quand le choix a ete rouvert depuis l'app : on peut l'annuler.
  bool get canCancelSetup =>
      ref.read(sharedPreferencesProvider).getBool(_changingKey) ?? false;

  /// Retour sans rien changer : l'ancien rattachement est conserve.
  Future<void> cancelSetup() async {
    final preferences = ref.read(sharedPreferencesProvider);
    await Future.wait([
      preferences.setBool(_configuredKey, true),
      preferences.remove(_changingKey),
    ]);
    state = Membership(
      isConfigured: true,
      districtId: preferences.getString(_districtIdKey),
      districtName: preferences.getString(_districtNameKey),
      churchId: preferences.getString(_churchIdKey),
      churchName: preferences.getString(_churchNameKey),
    );
  }
}
