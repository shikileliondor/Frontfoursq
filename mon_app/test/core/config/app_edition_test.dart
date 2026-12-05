import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursquare_civ/app/app.dart';
import 'package:foursquare_civ/core/config/app_edition.dart';
import 'package:foursquare_civ/core/network/api_client.dart';
import 'package:foursquare_civ/features/membership/presentation/membership_provider.dart';
import 'package:foursquare_civ/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:foursquare_civ/features/privacy/data/privacy_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

  testWidgets('pilot edition opens home on its church, with no attachment', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'has_completed_onboarding': true});
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          lockedChurchProvider.overrideWithValue(_pilot),
        ],
        child: const FoursquareApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Ni choix du district, ni ecran « Rejoindre mon eglise ».
    expect(find.text('Choisir mon district'), findsNothing);
    expect(find.text('Rejoindre mon église'), findsNothing);
    expect(find.text('Continuer sans rattachement'), findsNothing);
    expect(find.text('Accueil'), findsWidgets);
    expect(find.text('Église Pilote'), findsWidgets);
    // Rien n'est enregistre : l'eglise vient du build.
    expect(preferences.getString('membership_church_id'), isNull);

    // Seule question : les notifications, qui disent l'association a l'eglise.
    expect(
      find.textContaining('cette église sera associée à votre appareil'),
      findsOneWidget,
    );
    expect(find.text('Lire la Politique de confidentialité'), findsOneWidget);
  });

  group('pilot device registration', () {
    late SharedPreferences preferences;
    late List<Map<String, dynamic>> consents;

    ProviderContainer container({LockedChurch? church = _pilot}) {
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          lockedChurchProvider.overrideWithValue(church),
          apiClientProvider.overrideWithValue(
            ApiClient(
              baseUrl: 'https://example.test/api/v1',
              client: MockClient((request) async {
                if (request.url.path.endsWith('/privacy/consents')) {
                  consents.add(
                    jsonDecode(request.body) as Map<String, dynamic>,
                  );
                }
                return http.Response(
                  jsonEncode({'success': true, 'data': {}}),
                  200,
                  headers: {'content-type': 'application/json'},
                );
              }),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        // Ancien choix d'un testeur : ignore dans l'edition REVAPP.
        'membership_church_id': 'old-choice',
      });
      preferences = await SharedPreferences.getInstance();
      consents = [];
    });

    test('declares the church only once notifications are accepted', () async {
      final app = container();
      final privacy = app.read(privacyRepositoryProvider);
      expect(app.read(membershipProvider).churchId, 'church-1');
      expect(privacy.deviceChurchId, isNull);

      await privacy.setPushNotifications(true);

      expect(privacy.deviceChurchId, 'church-1');
      expect(consents.map((body) => body['purpose']), [
        'PUSH_NOTIFICATIONS',
        'CHURCH_PERSONALIZATION',
      ]);
      expect(consents.last['church_id'], 'church-1');
    });

    test('turning notifications off detaches the church', () async {
      await preferences.setBool(PushConsent.key, true);
      final privacy = container().read(privacyRepositoryProvider);
      expect(privacy.deviceChurchId, 'church-1');

      await privacy.setPushNotifications(false);

      expect(privacy.deviceChurchId, isNull);
    });

    test('national edition keeps the chosen church', () {
      final privacy = container(church: null).read(privacyRepositoryProvider);
      expect(privacy.deviceChurchId, 'old-choice');
    });
  });
}

const _pilot = LockedChurch(
  id: 'church-1',
  name: 'Église Pilote',
  districtId: 'district-1',
  districtName: 'District Test',
);
