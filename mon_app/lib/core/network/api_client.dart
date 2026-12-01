import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../features/onboarding/presentation/providers/onboarding_providers.dart';
import 'api_config.dart';
import 'api_response_cache.dart';
import 'offline_status.dart';

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    cache: ApiResponseCache(ref.watch(sharedPreferencesProvider)),
    onSourceChanged: (isOffline, cachedAt) {
      final controller = ref.read(offlineStatusProvider.notifier);
      isOffline
          ? controller.reportCached(cachedAt!)
          : controller.reportOnline();
    },
  ),
);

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
  const ApiResponse(
    this.data,
    this.meta, {
    this.isFromCache = false,
    this.cachedAt,
  });

  final Object? data;
  final Object? meta;
  final bool isFromCache;
  final DateTime? cachedAt;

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
  ApiClient({
    http.Client? client,
    String? baseUrl,
    this.cache,
    this.onSourceChanged,
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final String _baseUrl;
  final ApiResponseCache? cache;
  final void Function(bool isOffline, DateTime? cachedAt)? onSourceChanged;

  Future<ApiResponse> get(String path, {Map<String, String> query = const {}}) {
    final uri = Uri.parse(
      '$_baseUrl$path',
    ).replace(queryParameters: query.isEmpty ? null : query);
    return _send(
      path,
      () => _client.get(uri, headers: const {'Accept': 'application/json'}),
      cacheKey: uri.toString(),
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
    Future<http.Response> Function() request, {
    String? cacheKey,
  }) async {
    late final http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 20));
    } on TimeoutException {
      final cached = _readCache(cacheKey);
      if (cached != null) return cached;
      throw const ApiException.timeout();
    } on http.ClientException {
      final cached = _readCache(cacheKey);
      if (cached != null) return cached;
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
      if (response.statusCode >= 500) {
        final cached = _readCache(cacheKey);
        if (cached != null) return cached;
      }
      throw ApiException(
        'HTTP ${response.statusCode} sur $path',
        kind: ApiFailureKind.server,
        statusCode: response.statusCode,
        fields: _fields(decoded),
      );
    }
    if (!isJson) {
      final cached = _readCache(cacheKey);
      if (cached != null) return cached;
      throw const ApiException(
        'Réponse JSON invalide',
        kind: ApiFailureKind.invalidResponse,
      );
    }
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      final cached = _readCache(cacheKey);
      if (cached != null) return cached;
      throw ApiException('Reponse invalide sur $path');
    }
    if (cacheKey != null) {
      try {
        await cache?.write(cacheKey, decoded);
      } catch (_) {
        // Une panne du stockage ne doit jamais masquer une reponse reseau.
      }
    }
    onSourceChanged?.call(false, null);
    return ApiResponse(decoded['data'], decoded['meta']);
  }

  ApiResponse? _readCache(String? cacheKey) {
    if (cacheKey == null) return null;
    final cached = cache?.read(cacheKey);
    if (cached == null) return null;
    onSourceChanged?.call(true, cached.savedAt);
    return ApiResponse(
      cached.payload['data'],
      cached.payload['meta'],
      isFromCache: true,
      cachedAt: cached.savedAt,
    );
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
