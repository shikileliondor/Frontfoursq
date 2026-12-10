/// Lecture tolerante des reponses de l'API : un champ absent, vide ou "null"
/// donne `null`. Jamais de valeur inventee a la place.
String? readString(Map<String, dynamic>? json, List<String> keys) {
  if (json == null) return null;
  for (final key in keys) {
    final value = json[key];
    if (value == null || value is Map || value is List) continue;
    final text = value.toString().trim();
    if (text.isNotEmpty && text != 'null') return text;
  }
  return null;
}

Map<String, dynamic>? readMap(Map<String, dynamic>? json, String key) {
  final value = json?[key];
  return value is Map<String, dynamic> ? value : null;
}

List<Map<String, dynamic>> readList(Map<String, dynamic>? json, String key) {
  final value = json?[key];
  return value is List ? value.whereType<Map<String, dynamic>>().toList() : [];
}

DateTime? readDate(Map<String, dynamic> json, List<String> keys) {
  final raw = readString(json, keys);
  return raw == null ? null : DateTime.tryParse(raw)?.toLocal();
}

double? readDouble(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is num) return value.toDouble();
  return value == null ? null : double.tryParse(value.toString());
}

/// Texte lisible : balises HTML retirees, paragraphes conserves.
String? readText(Map<String, dynamic> json, List<String> keys) {
  final raw = readString(json, keys);
  if (raw == null) return null;
  final text = plainText(raw);
  return text.isEmpty ? null : text;
}

/// Les medias arrivent en URL directe ou en objet `{url: ...}`.
String? readMediaUrl(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    final url = value is Map<String, dynamic>
        ? readString(value, ['url', 'full_url'])
        : (value is String ? value.trim() : null);
    if (url != null && url.startsWith('http')) return url;
  }
  return null;
}

/// Miniature d'un media (`thumb_url`), sinon l'image d'origine.
String? readMediaThumbUrl(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    final thumb = value is Map<String, dynamic>
        ? readString(value, ['thumb_url'])
        : null;
    if (thumb != null && thumb.startsWith('http')) return thumb;
  }
  return readMediaUrl(json, keys);
}

String plainText(String raw) {
  return raw
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</(p|div|h[1-6]|li)>', caseSensitive: false), '\n\n')
      .replaceAll(RegExp('<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&rsquo;', '’')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r' ?\n ?'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
