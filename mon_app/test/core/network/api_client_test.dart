import 'package:foursquare_civ/core/network/api_client.dart';
import 'package:foursquare_civ/core/network/api_response_cache.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('maps a client failure to an offline error', () async {
    final client = MockClient((_) => throw http.ClientException('offline'));
    final api = ApiClient(client: client, baseUrl: 'https://example.test');

    await expectLater(
      api.get('/home'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiFailureKind.network,
        ),
      ),
    );
  });

  test('maps an HTTP failure to a server error', () async {
    final client = MockClient((_) async => http.Response('{}', 503));
    final api = ApiClient(client: client, baseUrl: 'https://example.test');

    await expectLater(
      api.get('/home'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.kind, 'kind', ApiFailureKind.server)
            .having((error) => error.statusCode, 'statusCode', 503),
      ),
    );
  });

  test('maps malformed JSON to an invalid response error', () async {
    final client = MockClient((_) async => http.Response('not-json', 200));
    final api = ApiClient(client: client, baseUrl: 'https://example.test');

    await expectLater(
      api.get('/home'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiFailureKind.invalidResponse,
        ),
      ),
    );
  });

  test('returns the last successful GET response while offline', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final cache = ApiResponseCache(preferences);
    final online = ApiClient(
      client: MockClient(
        (_) async => http.Response(
          '{"success":true,"data":{"title":"Disponible"},"meta":null}',
          200,
        ),
      ),
      baseUrl: 'https://example.test',
      cache: cache,
    );

    final fresh = await online.get('/news/1');
    expect(fresh.object?['title'], 'Disponible');
    expect(fresh.isFromCache, isFalse);

    final offline = ApiClient(
      client: MockClient((_) => throw http.ClientException('offline')),
      baseUrl: 'https://example.test',
      cache: cache,
    );
    final cached = await offline.get('/news/1');

    expect(cached.object?['title'], 'Disponible');
    expect(cached.isFromCache, isTrue);
    expect(cached.cachedAt, isNotNull);
  });

  test('does not reuse a GET cache for POST requests', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final api = ApiClient(
      client: MockClient((request) {
        if (request.method == 'GET') {
          return Future.value(
            http.Response('{"success":true,"data":[],"meta":null}', 200),
          );
        }
        throw http.ClientException('offline');
      }),
      baseUrl: 'https://example.test',
      cache: ApiResponseCache(preferences),
    );

    await api.get('/events');
    await expectLater(
      api.post('/events', const {'title': 'Test'}),
      throwsA(isA<ApiException>()),
    );
  });
}
