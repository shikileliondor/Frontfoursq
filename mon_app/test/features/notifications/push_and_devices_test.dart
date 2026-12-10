import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:foursquare_civ/core/network/api_client.dart';
import 'package:foursquare_civ/features/notifications/application/notification_registration_service.dart';
import 'package:foursquare_civ/features/notifications/application/push_notifications.dart';
import 'package:foursquare_civ/features/events/data/event_repository.dart';
import 'package:foursquare_civ/features/home/data/home_repository.dart';
import 'package:foursquare_civ/features/news/data/news_repository.dart';
import 'package:foursquare_civ/features/notifications/data/device_registration_api_client.dart';
import 'package:foursquare_civ/features/notifications/data/notification_feed.dart';
import 'package:foursquare_civ/features/polls/polls.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('routeForNotification', () {
    test('méditation : ouvre le détail, ou la liste sans identifiant', () {
      expect(
        routeForNotification({
          'type': 'DAILY_MEDITATION',
          'daily_meditation_id': 'd1',
        }),
        '/meditations/d1',
      );
      expect(
        routeForNotification({'type': 'daily_meditation'}),
        '/meditations',
      );
    });

    test('verset, actualité, événement, général', () {
      expect(routeForNotification({'type': 'DAILY_VERSE'}), '/verses');
      expect(
        routeForNotification({'type': 'news', 'news_id': 'n1'}),
        '/article/n1',
      );
      expect(
        routeForNotification({'type': 'EVENT', 'event_id': 'e1'}),
        '/event/e1',
      );
      expect(routeForNotification({'type': 'GENERAL'}), isNull);
      expect(routeForNotification({'type': 'news'}), isNull);
    });

    test('sondage : ouvre le sondage, ou la liste sans identifiant', () {
      expect(
        routeForNotification({'type': 'POLL', 'poll_id': 'p1'}),
        '/polls/p1',
      );
      expect(routeForNotification({'type': 'poll'}), '/polls');
    });

    test('type inconnu ou identifiant absent : ouvre la cloche', () {
      expect(notificationTapRoute({'type': 'GENERAL'}), '/notifications');
      expect(notificationTapRoute({'type': 'NEWS'}), '/notifications');
      expect(notificationTapRoute({'type': 'AUTRE'}), '/notifications');
      expect(notificationTapRoute(const {}), '/notifications');
      expect(
        notificationTapRoute({
          'notification_id': 'x',
          'type': 'NEWS',
          'news_id': 'n1',
        }),
        '/article/n1',
      );
    });

    test("recharge la cloche, l'accueil et la liste du type", () {
      expect(providersToRefresh({'type': 'POLL'}), [
        notificationsProvider,
        homeProvider,
        pollsProvider,
      ]);
      expect(providersToRefresh({'type': 'GENERAL'}), [
        notificationsProvider,
        homeProvider,
      ]);
      expect(providersToRefresh({'type': 'NEWS'}), contains(newsListProvider));
      expect(providersToRefresh({'type': 'EVENT'}), contains(eventsProvider));
    });
  });

  test("POST /devices envoie l'église et la préférence", () async {
    late Map<String, dynamic> sent;
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((request) async {
        expect(request.url.toString(), 'https://api.test/devices');
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response('{"success":true,"data":{}}', 201);
      }),
    );

    await DeviceRegistrationApiClient(api: api).registerDevice(
      const DeviceRegistration(
        fcmToken: 't',
        platform: 'android',
        appVersion: '1.0.0',
        churchId: 'c1',
        notificationsEnabled: false,
      ),
    );

    expect(sent, {
      'fcm_token': 't',
      'platform': 'android',
      'app_version': '1.0.0',
      'church_id': 'c1',
      'notifications_enabled': false,
    });
  });

  test('ApiClient.post remonte les erreurs de validation (422)', () async {
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient(
        (_) async => http.Response(
          '{"success":false,"error":{"fields":{"email":["Invalide"]}}}',
          422,
        ),
      ),
    );

    await expectLater(
      api.post('/privacy/data-requests', const {}),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 422)
            .having((e) => e.fields, 'fields', {'email': 'Invalide'}),
      ),
    );
  });
}
