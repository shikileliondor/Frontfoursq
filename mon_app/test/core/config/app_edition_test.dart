import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursquare_civ/app/app.dart';
import 'package:foursquare_civ/core/config/app_edition.dart';
import 'package:foursquare_civ/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _revappConfig() =>
    jsonDecode(File('config/revapp.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('config/revapp.json fills every edition key', () {
    final config = _revappConfig();
    for (final key in [
      'APP_NAME',
      'APP_FULL_NAME',
      'CHURCH_ID',
      'CHURCH_NAME',
      'DISTRICT_ID',
      'DISTRICT_NAME',
    ]) {
      expect(config[key], isA<String>(), reason: key);
      expect((config[key] as String).trim(), isNotEmpty, reason: key);
    }
  });

  // Lance avec --dart-define-from-file=config/revapp.json pour verifier que
  // les valeurs (accents compris) arrivent intactes dans l'app.
  test('build defines match the config file when given', () {
    final church = AppEdition.church;
    if (church == null) {
      expect(AppEdition.name, 'Foursquare CI');
      return;
    }
    final config = _revappConfig();
    expect(AppEdition.name, config['APP_NAME']);
    expect(AppEdition.fullName, config['APP_FULL_NAME']);
    expect(church.id, config['CHURCH_ID']);
    expect(church.name, config['CHURCH_NAME']);
    expect(church.districtId, config['DISTRICT_ID']);
    expect(church.districtName, config['DISTRICT_NAME']);
  });

  testWidgets('pilot edition offers only its church, then opens home', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'has_completed_onboarding': true});
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          lockedChurchProvider.overrideWithValue(
            const LockedChurch(
              id: 'church-1',
              name: 'Église Pilote',
              districtId: 'district-1',
              districtName: 'District Test',
            ),
          ),
        ],
        child: const FoursquareApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choisir mon district'), findsNothing);
    expect(find.text('Église Pilote'), findsOneWidget);

    await tester.tap(find.text('Rejoindre mon église'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmer mon choix'));
    await tester.pumpAndSettle();

    expect(preferences.getString('membership_church_id'), 'church-1');
    expect(preferences.getString('membership_district_id'), 'district-1');
    expect(find.text('Accueil'), findsWidgets);
  });
}
