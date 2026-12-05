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

  test('home : bannières et église suggérée', () {
    final home = homeSnapshotFromJson({
      'banners': [
        {
          'id': 'b1',
          'title': 'Convention',
          'button_text': 'Voir',
          'link_type': 'EVENT',
          'event_id': 'e1',
          'media': _image,
        },
        {'id': 'b2', 'title': 'Site', 'link_type': 'EXTERNAL', 'external_url': 'https://site.test'},
        {'id': 'b3', 'title': 'Info', 'link_type': 'NONE'},
        {'id': 'b4'},
      ],
      'launch_church': {
        'id': 'c1',
        'name': 'Église Centrale',
        'district_id': 'd1',
        'district': {'id': 'd1', 'name': 'Abidjan Nord'},
      },
    });
    expect(home.banners.map((banner) => banner.id), ['b1', 'b2', 'b3']);
    expect(home.banners[0].route, '/event/e1');
    expect(home.banners[0].imageUrl, _image['url']);
    expect(home.banners[1].route, isNull);
    expect(home.banners[1].external, 'https://site.test');
    expect(home.banners[2].isTappable, isFalse);
    expect(home.launchChurch?.name, 'Église Centrale');
    expect(home.launchChurch?.districtName, 'Abidjan Nord');
    expect(homeSnapshotFromJson({'launch_church': null}).launchChurch, isNull);
  });

  test('notification de sondage et expiration', () {
    final poll = notificationFromJson({
      'id': 'n3',
      'title': 'Sondage',
      'type': 'POLL',
      'poll_id': 'p1',
      'expires_at': '2026-01-01T00:00:00Z',
    });
    expect(poll.pollId, 'p1');
    expect(poll.isExpiredAt(DateTime.utc(2026, 1, 2)), isTrue);
    expect(poll.isExpiredAt(DateTime.utc(2025, 12, 31)), isFalse);
  });

  test("l'historique ignore ce qui a été envoyé avant l'installation", () {
    final installed = DateTime.utc(2026, 12, 5, 10, 30);
    final now = DateTime.utc(2026, 12, 6);
    AppNotification sentAt(String date) =>
        notificationFromJson({'id': date, 'title': 'T', 'sent_at': date});

    expect(
      sentAt('2026-12-03T21:42:00Z').isVisible(now: now, since: installed),
      isFalse,
    );
    expect(
      sentAt('2026-12-05T11:00:00Z').isVisible(now: now, since: installed),
      isTrue,
    );
  });
}
