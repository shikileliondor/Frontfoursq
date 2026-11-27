import 'package:foursquare_civ/core/network/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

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
}
