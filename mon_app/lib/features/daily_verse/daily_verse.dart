import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/json.dart';
import '../../core/network/paged.dart';

class DailyVerse {
  const DailyVerse({
    required this.id,
    required this.text,
    required this.reference,
    this.bibleVersion,
    this.publicationDate,
  });

  final String id;
  final String text;
  final String reference;
  final String? bibleVersion;
  final DateTime? publicationDate;

  /// « {text} » — {reference} ({bible_version})
  String get shareText {
    final version = bibleVersion == null ? '' : ' ($bibleVersion)';
    return '« $text »\n— $reference$version';
  }
}

/// `null` si le verset n'a ni texte ni reference.
DailyVerse? dailyVerseFromJson(Map<String, dynamic>? json) {
  if (json == null) return null;
  final text = readString(json, ['text']);
  final reference = readString(json, ['reference']);
  if (text == null || reference == null) return null;
  return DailyVerse(
    id: readString(json, ['id']) ?? '',
    text: text,
    reference: reference,
    bibleVersion: readString(json, ['bible_version']),
    publicationDate: readDate(json, ['publication_date']),
  );
}

final versesProvider =
    AsyncNotifierProvider<VersesNotifier, PagedList<DailyVerse>>(
      VersesNotifier.new,
    );

class VersesNotifier extends PagedNotifier<DailyVerse> {
  @override
  String get path => '/verses';

  @override
  DailyVerse parse(Map<String, dynamic> json) => dailyVerseFromJson(json)!;
}
