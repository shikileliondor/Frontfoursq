import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursquare_civ/features/churches/data/church_repository.dart';
import 'package:foursquare_civ/features/churches/domain/models/church.dart';
import 'package:foursquare_civ/features/churches/presentation/pages/church_detail_page.dart';
import 'package:foursquare_civ/features/churches/presentation/widgets/pastoral_team.dart';

const _wave = 'https://pay.wave.com/m/M_ci_XF7Fts2YKKpD/c/ci/';

Church _church({String? donationUrl, List<Map<String, dynamic>>? leaders}) =>
    churchFromJson({
      'id': 'c1',
      'name': 'Église Foursquare Niangon Révélation',
      'donation_url': donationUrl,
      'leaders': leaders,
    });

Future<void> _pump(WidgetTester tester, Church church) => tester.pumpWidget(
  ProviderScope(
    child: MaterialApp(
      home: ChurchDetailPage(id: church.id, initial: church),
    ),
  ),
);

void main() {
  group('churchFromJson', () {
    test('reads the donation link and the published team, in order', () {
      final church = _church(
        donationUrl: _wave,
        leaders: [
          {
            'id': 'l1',
            'name': 'Pasteur Kouadio',
            'position': 'Pasteur principal',
            'description': 'Berger de l’assemblée.',
            'photo': {'url': 'https://api.example.test/storage/p.jpg'},
            'display_order': 0,
          },
          {'id': 'l2', 'name': 'Diacre Yao', 'position': null, 'photo': null},
        ],
      );

      expect(church.donationUrl, _wave);
      expect(church.leaders.map((l) => l.name), [
        'Pasteur Kouadio',
        'Diacre Yao',
      ]);
      expect(church.leaders.first.position, 'Pasteur principal');
      expect(church.leaders.first.description, 'Berger de l’assemblée.');
      expect(
        church.leaders.first.photoUrl,
        'https://api.example.test/storage/p.jpg',
      );
      expect(church.leaders.last.position, isNull);
      expect(church.leaders.last.photoUrl, isNull);
    });

    test('tolerates missing or null fields', () {
      final church = churchFromJson({'id': 'c1', 'name': 'Ananeraie'});

      expect(church.donationUrl, isNull);
      expect(church.leaders, isEmpty);
      expect(_church().leaders, isEmpty);
    });
  });

  group('ChurchDetailPage', () {
    testWidgets('hides the team and the donate button when absent', (
      tester,
    ) async {
      await _pump(tester, _church());

      expect(find.byKey(const Key('church-leaders')), findsNothing);
      expect(find.text('Équipe pastorale et responsable'), findsNothing);
      expect(find.byKey(const Key('church-donate')), findsNothing);
    });

    testWidgets('shows the team and the donate button when provided', (
      tester,
    ) async {
      await _pump(
        tester,
        _church(
          donationUrl: _wave,
          leaders: [
            {'name': 'Pasteur Kouadio', 'position': 'Pasteur principal'},
          ],
        ),
      );

      expect(find.byKey(const Key('church-donate')), findsOneWidget);
      expect(find.text('Faire un don'), findsOneWidget);
      expect(find.text('Équipe pastorale et responsable'), findsOneWidget);
      expect(find.text('Pasteur Kouadio'), findsOneWidget);
      expect(find.text('Pasteur principal'), findsOneWidget);
    });

    testWidgets('justifies the leader description in the details sheet', (
      tester,
    ) async {
      const description =
          'Berger de l’assemblée et accompagnateur de la communauté.';
      await _pump(
        tester,
        _church(
          leaders: [
            {
              'name': 'Pasteur Kouadio',
              'position': 'Pasteur principal',
              'description': description,
            },
          ],
        ),
      );

      await tester.tap(find.text('Pasteur Kouadio'));
      await tester.pumpAndSettle();

      final descriptionText = tester.widget<Text>(find.text(description));
      expect(descriptionText.textAlign, TextAlign.justify);
    });

    testWidgets('shows social links as logos, never as raw addresses', (
      tester,
    ) async {
      const facebook = 'https://facebook.com/foursquare.niangon';
      const tiktok = 'https://tiktok.com/@foursquare.niangon';
      await _pump(
        tester,
        churchFromJson({
          'id': 'c1',
          'name': 'Église Foursquare Niangon Révélation',
          'official_whatsapp': '+2250700000000',
          'facebook_url': facebook,
          'social': {'tiktok': tiktok, 'instagram': ''},
        }),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('church-social-links')),
        200,
      );

      expect(find.byKey(const Key('social-facebook')), findsOneWidget);
      expect(find.byKey(const Key('social-tiktok')), findsOneWidget);
      expect(find.byKey(const Key('social-instagram')), findsNothing);
      expect(find.byTooltip('Facebook'), findsOneWidget);
      expect(find.text(facebook), findsNothing);
      expect(find.text(tiktok), findsNothing);
    });

    testWidgets('shows the pastor with his photo and the assistant pastor', (
      tester,
    ) async {
      final church = churchFromJson({
        'id': 'c1',
        'name': 'Église Foursquare Niangon Révélation',
        'pastor_name': 'Prophète Kouame Dieudonné',
        'pastor_photo': {
          'url': 'https://api.example.test/storage/p.jpg',
          'thumb_url': 'https://api.example.test/storage/p-thumb.jpg',
        },
        'assistant_pastor_name': 'Pasteur Yao',
        'assistant_pastor_photo': null,
      });
      expect(church.pastorPhotoUrl, 'https://api.example.test/storage/p.jpg');
      expect(
        church.pastorPhotoThumbUrl,
        'https://api.example.test/storage/p-thumb.jpg',
      );
      expect(church.assistantPastorPhotoUrl, isNull);

      await _pump(tester, church);
      await tester.scrollUntilVisible(find.text('Pasteur adjoint'), 200);

      expect(find.text('Pasteur'), findsOneWidget);
      expect(find.text('Prophète Kouame Dieudonné'), findsOneWidget);
      expect(find.text('Pasteur Yao'), findsOneWidget);
      expect(find.byType(PastorRow), findsNWidgets(2));
    });

    testWidgets('no assistant line when none is set', (tester) async {
      await _pump(
        tester,
        churchFromJson({'id': 'c1', 'name': 'Église', 'pastor_name': 'P. K.'}),
      );
      expect(find.text('Pasteur adjoint'), findsNothing);
      expect(find.byType(PastorRow), findsOneWidget);
    });
  });
}
