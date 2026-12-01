import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class CachedApiResponse {
  const CachedApiResponse({required this.payload, required this.savedAt});

  final Map<String, dynamic> payload;
  final DateTime savedAt;
}

/// Cache persistant des reponses GET. Le format est volontairement isole pour
/// pouvoir remplacer SharedPreferences par SQLite sans toucher aux ecrans.
class ApiResponseCache {
  ApiResponseCache(this._preferences);

  static const _prefix = 'api_cache_v1_';
  static const _maxEntries = 80;
  final SharedPreferences _preferences;

  String _key(String requestUrl) =>
      '$_prefix${base64Url.encode(utf8.encode(requestUrl))}';

  CachedApiResponse? read(String requestUrl) {
    final raw = _preferences.getString(_key(requestUrl));
    if (raw == null) return null;

    try {
      final stored = jsonDecode(raw);
      if (stored case {
        'saved_at': final String savedAt,
        'payload': final Map<String, dynamic> payload,
      }) {
        final date = DateTime.tryParse(savedAt);
        if (date != null && payload['success'] == true) {
          return CachedApiResponse(payload: payload, savedAt: date);
        }
      }
    } on FormatException {
      // Une entree corrompue est simplement ignoree.
    }
    return null;
  }

  Future<void> write(String requestUrl, Map<String, dynamic> payload) async {
    final stored = jsonEncode({
      'saved_at': DateTime.now().toUtc().toIso8601String(),
      'payload': payload,
    });
    await _preferences.setString(_key(requestUrl), stored);
    await _prune();
  }

  Future<void> _prune() async {
    final keys = _preferences
        .getKeys()
        .where((key) => key.startsWith(_prefix))
        .toList();
    if (keys.length <= _maxEntries) return;

    keys.sort((a, b) {
      DateTime savedAt(String key) {
        try {
          final stored = jsonDecode(_preferences.getString(key) ?? '');
          if (stored case {'saved_at': final String value}) {
            return DateTime.tryParse(value) ??
                DateTime.fromMillisecondsSinceEpoch(0);
          }
        } on FormatException {
          // Une entree illisible est traitee comme la plus ancienne.
        }
        return DateTime.fromMillisecondsSinceEpoch(0);
      }

      return savedAt(a).compareTo(savedAt(b));
    });
    for (final key in keys.take(keys.length - _maxEntries)) {
      await _preferences.remove(key);
    }
  }
}
