import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'api_config.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

enum ApiFailureKind { network, timeout, server, invalidResponse }

class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.kind = ApiFailureKind.invalidResponse,
    this.statusCode,
    this.fields = const {},
  });

  const ApiException.network()
    : message = 'Connexion au serveur impossible',
      kind = ApiFailureKind.network,
      statusCode = null,
      fields = const {};

  const ApiException.timeout()
    : message = "Le serveur met trop de temps à répondre",
      kind = ApiFailureKind.timeout,
      statusCode = null,
      fields = const {};

  final String message;
  final ApiFailureKind kind;
  final int? statusCode;

  /// Erreurs de validation (`422`) : champ -> message.
  final Map<String, String> fields;

  String get userTitle => switch (kind) {
    ApiFailureKind.network => 'Connexion impossible',
    ApiFailureKind.timeout => 'Connexion trop lente',
    ApiFailureKind.server => 'Service indisponible',
    ApiFailureKind.invalidResponse => 'Une erreur est survenue',
  };

  String get userMessage => switch (kind) {
    ApiFailureKind.network =>
      'Vérifiez votre connexion internet puis réessayez.',
    ApiFailureKind.timeout =>
      'La réponse prend trop de temps. Réessayez dans quelques instants.',
    ApiFailureKind.server =>
      'Le service rencontre un problème temporaire. Réessayez plus tard.',
    ApiFailureKind.invalidResponse =>
      "Les données reçues n'ont pas pu être affichées.",
  };

  @override
  String toString() => 'ApiException: $message';
}

/// Reponse `{success: true, data: ..., meta: ...}` de l'API.
class ApiResponse {
  const ApiResponse(this.data, this.meta);

  final Object? data;
  final Object? meta;

  List<Map<String, dynamic>> get items => switch (data) {
    final List<dynamic> list => list.whereType<Map<String, dynamic>>().toList(),
    _ => const [],
  };

  Map<String, dynamic>? get object => switch (data) {
    final Map<String, dynamic> map => map,
    _ => null,
  };

  int get lastPage => switch (meta) {
    {'last_page': final int page} => page,
    _ => 1,
  };
}

class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final String _baseUrl;

  Future<ApiResponse> get(String path, {Map<String, String> query = const {}}) {
    final uri = Uri.parse(
      '$_baseUrl$path',
    ).replace(queryParameters: query.isEmpty ? null : query);
    return _send(
      path,
      () => _client.get(uri, headers: const {'Accept': 'application/json'}),
    );
  }

  Future<ApiResponse> post(String path, Map<String, Object?> body) {
    return _send(
      path,
      () => _client.post(
        Uri.parse('$_baseUrl$path'),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      ),
    );
  }

  Future<ApiResponse> _send(
    String path,
    Future<http.Response> Function() request,
  ) async {
    late final http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const ApiException.timeout();
    } on http.ClientException {
      throw const ApiException.network();
    }

    // Toujours en UTF-8 : sans charset dans l'en-tete, `response.body`
    // decoderait en latin-1 et casserait les accents.
    Object? decoded;
    var isJson = true;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      isJson = false;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'HTTP ${response.statusCode} sur $path',
        kind: ApiFailureKind.server,
        statusCode: response.statusCode,
        fields: _fields(decoded),
      );
    }
    if (!isJson) {
      throw const ApiException(
        'Réponse JSON invalide',
        kind: ApiFailureKind.invalidResponse,
      );
    }
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw ApiException('Reponse invalide sur $path');
    }
    return ApiResponse(decoded['data'], decoded['meta']);
  }

  static Map<String, String> _fields(Object? decoded) {
    final fields = switch (decoded) {
      {'error': {'fields': final Map<String, dynamic> map}} => map,
      _ => const <String, dynamic>{},
    };
    return {
      for (final MapEntry(:key, :value) in fields.entries)
        key: value is List ? value.join('\n') : '$value',
    };
  }
}
