import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursquare_civ/features/onboarding/presentation/pages/onboarding_page.dart';

void main() {
  Future<void> pumpOnboarding(
    WidgetTester tester, {
    required Future<void> Function() onCompleted,
  }) async {
    await tester.pumpWidget(
      MaterialApp(home: OnboardingPage(onCompleted: onCompleted)),
    );
  }

  testWidgets('affiche un seul écran de bienvenue', (tester) async {
    await pumpOnboarding(tester, onCompleted: () async {});

    expect(find.byKey(const Key('onboarding-logo')), findsOneWidget);
    expect(
      find.text("Bienvenue chez Foursquare Côte d'Ivoire"),
      findsOneWidget,
    );
    expect(find.text('Commencer'), findsOneWidget);
    expect(find.text('Passer'), findsNothing);
  });

  testWidgets('Commencer termine la présentation une seule fois', (
    tester,
  ) async {
    var completionCount = 0;
    await pumpOnboarding(tester, onCompleted: () async => completionCount++);

    await tester.tap(find.text('Commencer'));
    await tester.pumpAndSettle();

    expect(completionCount, 1);
  });

  testWidgets('tient sur un petit téléphone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpOnboarding(tester, onCompleted: () async {});
    expect(tester.takeException(), isNull);
  });
}
