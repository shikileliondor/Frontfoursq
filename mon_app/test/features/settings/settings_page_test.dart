import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursquare_civ/core/config/app_edition.dart';
import 'package:foursquare_civ/features/discover/discover.dart';
import 'package:foursquare_civ/features/home/data/home_repository.dart';
import 'package:foursquare_civ/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:foursquare_civ/features/settings/presentation/settings_page.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pump(
  WidgetTester tester, {
  Map<String, Object> preferences = const {},
  String? donationUrl,
  SocialLinks socialLinks = const SocialLinks(),
  LockedChurch? lockedChurch,
}) async {
  // Ecran haut : toute la page est construite, du rattachement a la version.
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(400, 2400);
  addTearDown(tester.view.reset);
  PackageInfo.setMockInitialValues(
    appName: 'Foursquare CI',
    packageName: 'ci.foursquare',
    version: '1.2.3',
    buildNumber: '45',
    buildSignature: '',
  );
  SharedPreferences.setMockInitialValues({
    'membership_configured': true,
    ...preferences,
  });
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        donationUrlProvider.overrideWithValue(donationUrl),
        socialLinksProvider.overrideWithValue(socialLinks),
        lockedChurchProvider.overrideWithValue(lockedChurch),
      ],
      child: const MaterialApp(home: SettingsPage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('groups membership, preferences, privacy and version', (
    tester,
  ) async {
    await _pump(
      tester,
      preferences: {
        'membership_church_id': 'c1',
        'membership_church_name': 'Église Foursquare Niangon',
        'membership_district_name': 'District Abidjan Ouest',
      },
      donationUrl: 'https://pay.wave.com/m/test',
      socialLinks: const SocialLinks(facebook: 'https://facebook.com/fsq'),
    );

    expect(find.text('Église Foursquare Niangon'), findsOneWidget);
    expect(find.text('District Abidjan Ouest'), findsOneWidget);
    expect(find.text("Changer d'église"), findsOneWidget);
    expect(
      find.text('National, votre district et votre église'),
      findsOneWidget,
    );
    expect(find.text('Faire un don'), findsOneWidget);
    expect(find.text('Exercer mes droits'), findsOneWidget);
    expect(find.text('Politique de confidentialité'), findsOneWidget);
    expect(find.text('Conditions d’utilisation'), findsOneWidget);
    expect(find.byKey(const Key('social-facebook')), findsOneWidget);
    expect(find.text('Version 1.2.3 (45)'), findsOneWidget);
  });

  testWidgets('visitor sees national scope and no donation without a link', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Mode visiteur'), findsOneWidget);
    expect(find.text('District non renseigné'), findsOneWidget);
    expect(find.text('Informations nationales'), findsOneWidget);
    expect(find.text('Faire un don'), findsNothing);
    expect(find.text('Nous suivre'), findsNothing);
  });

  testWidgets('Revelation edition shows its church with nothing to change', (
    tester,
  ) async {
    await _pump(
      tester,
      lockedChurch: const LockedChurch(
        id: 'rev',
        name: 'Église Foursquare Niangon Révélation',
        districtId: 'd1',
        districtName: 'District de la Côtière',
      ),
    );

    expect(find.text('Église Foursquare Niangon Révélation'), findsOneWidget);
    expect(find.text('District de la Côtière'), findsOneWidget);
    expect(find.text("Changer d'église"), findsNothing);
    expect(find.text('Gérer mon rattachement'), findsNothing);
  });
}
