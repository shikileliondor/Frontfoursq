import 'package:foursquare_civ/features/daily_verse/daily_verse.dart';
import 'package:foursquare_civ/features/discover/discover.dart';
import 'package:foursquare_civ/features/home/data/home_repository.dart';
import 'package:foursquare_civ/features/meditation/meditation.dart';
import 'package:foursquare_civ/features/notifications/data/notification_feed.dart';
import 'package:flutter_test/flutter_test.dart';

const _image = {'id': 'm1', 'url': 'https://api.test/media/m1/file'};

void main() {
  group('verset', () {
    test('lit un verset complet et son texte de partage', () {
      final verse = dailyVerseFromJson({
        'id': 'v1',
        'text': 'Car Dieu a tant aimé le monde',
        'reference': 'Jean 3:16',
        'bible_version': 'LSG',
        'publication_date': '2026-11-27',
      })!;
      expect(verse.publicationDate, DateTime(2026, 11, 27));
      expect(
        verse.shareText,
        '« Car Dieu a tant aimé le monde »\n— Jean 3:16 (LSG)',
      );
    });

    test('version absente, ou verset vide', () {
      final verse = dailyVerseFromJson({
        'id': 'v',
        'text': 'T',
        'reference': 'R',
        'bible_version': null,
      })!;
      expect(verse.shareText, '« T »\n— R');
      expect(dailyVerseFromJson(null), isNull);
      expect(
        dailyVerseFromJson({'id': 'v', 'text': null, 'reference': 'R'}),
        isNull,
      );
    });
  });

  group('méditation', () {
    test('avec contenu, image et ligne auteur', () {
      final m = meditationFromJson({
        'id': 'd1',
        'title': 'La paix',
        'author': 'Pasteur K.',
        'scripture_reference': 'Ps 23',
        'publication_date': '2026-11-27',
        'image': _image,
        'excerpt': 'Début…',
        'content': '<p>Texte <strong>complet</strong></p>',
      })!;
      expect(m.byline, 'Ps 23 · Pasteur K.');
      expect(m.imageUrl, _image['url']);
      expect(m.content, contains('<strong>'));
      expect(m.shareText, 'La paix\nPs 23\n\nDébut…');
    });

    test('sans contenu ni champs facultatifs', () {
      final m = meditationFromJson({
        'id': 'd2',
        'title': 'T',
        'author': null,
        'scripture_reference': null,
        'image': null,
      })!;
      expect(m.content, isNull);
      expect(m.byline, isNull);
      expect(m.imageUrl, isNull);
    });
  });

  group('Découvrir', () {
    test('rubrique national-office avec responsables', () {
      final s = discoverSectionFromJson({
        'key': 'national-office',
        'title': 'Bureau national',
        'content': null,
        'image': null,
        'illustration': _image,
        'leaders': [
          {
            'name': 'A',
            'position': 'Président',
            'photo': _image,
            'is_published': true,
          },
          {'name': 'B', 'position': null, 'photo': null},
          {'name': 'Caché', 'is_published': false},
        ],
      })!;
      expect(s.content, isNull);
      expect(s.illustrationUrl, isNotNull);
      expect(s.leaders.map((l) => l.name), ['A', 'B']);
      expect(s.leaders.first.photoUrl, isNotNull);
      expect(s.leaders.last.photoUrl, isNull);
    });

    test('liens sociaux : seuls les renseignés comptent', () {
      expect(socialLinksFromJson(null).isEmpty, isTrue);
      final links = socialLinksFromJson({
        'facebook_url': 'https://fb',
        'tiktok_url': null,
        'youtube_url': '',
      });
      expect(links.facebook, 'https://fb');
      expect(links.tiktok, isNull);
      expect(links.youtube, isNull);
    });
  });

  test('home : verset, méditation et liens, ou rien', () {
    final home = homeSnapshotFromJson({
      'daily_verse': {'id': 'v', 'text': 'T', 'reference': 'R'},
      'daily_meditation': {'id': 'd', 'title': 'M', 'excerpt': 'E'},
      'social_links': {'youtube_url': 'https://yt'},
    });
    expect(home.dailyVerse?.reference, 'R');
    expect(home.dailyMeditation?.excerpt, 'E');
    expect(home.socialLinks.youtube, 'https://yt');

    final empty = homeSnapshotFromJson({
      'daily_verse': null,
      'daily_meditation': null,
      'social_links': null,
    });
    expect(empty.dailyVerse, isNull);
    expect(empty.dailyMeditation, isNull);
    expect(empty.socialLinks.isEmpty, isTrue);
  });

  test('notifications DAILY_VERSE et DAILY_MEDITATION', () {
    final verse = notificationFromJson({
      'id': 'n1',
      'title': 'Verset du jour · R',
      'type': 'DAILY_VERSE',
      'daily_verse_id': 'v1',
    });
    final meditation = notificationFromJson({
      'id': 'n2',
      'title': 'M',
      'type': 'daily_meditation',
      'daily_meditation_id': 'd1',
    });
    expect(verse.type, 'DAILY_VERSE');
    expect(verse.dailyVerseId, 'v1');
    expect(meditation.type, 'DAILY_MEDITATION');
    expect(meditation.meditationId, 'd1');
  });
}
