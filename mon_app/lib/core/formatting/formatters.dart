abstract final class FrenchDates {
  static const _months = [
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
  ];

  static const _monthAbbr = [
    'JANV',
    'FÉVR',
    'MARS',
    'AVR',
    'MAI',
    'JUIN',
    'JUIL',
    'AOÛT',
    'SEPT',
    'OCT',
    'NOV',
    'DÉC',
  ];

  static String day(DateTime d) => d.day.toString().padLeft(2, '0');

  static String monthAbbr(DateTime d) => _monthAbbr[d.month - 1];

  static String month(int month) => _months[month - 1];

  /// « 12 août 2026 »
  static String date(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  /// « 08h30 »
  static String time(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}h${d.minute.toString().padLeft(2, '0')}';

  /// « 12 – 16 août 2026 », « 31 août – 6 septembre 2026 »…
  static String range(DateTime start, DateTime? end) {
    if (end == null || _sameDay(start, end)) return date(start);
    if (start.year != end.year) return '${date(start)} – ${date(end)}';
    if (start.month != end.month) {
      return '${start.day} ${_months[start.month - 1]} – ${date(end)}';
    }
    return '${start.day} – ${date(end)}';
  }

  /// Un evenement saisi sans heure va de 00h00 a 23h59.
  static bool isAllDay(DateTime start, DateTime? end) {
    final startsAtMidnight = start.hour == 0 && start.minute == 0;
    final endsAtMidnight = end == null || (end.hour == 23 && end.minute == 59);
    return startsAtMidnight && endsAtMidnight;
  }

  /// « Aujourd'hui », « Demain », « Dans 3 jours » ; `null` au-dela d'une semaine.
  static String? relative(DateTime start, {DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    final days = _dateOnly(start).difference(today).inDays;
    return switch (days) {
      0 => "Aujourd'hui",
      1 => 'Demain',
      > 1 && < 7 => 'Dans $days jours',
      _ => null,
    };
  }

  /// « À l'instant », « Il y a 5 min », « Il y a 3 h », « Hier », puis la date.
  static String ago(DateTime moment, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final elapsed = current.difference(moment);
    if (elapsed.inMinutes < 1) return "À l'instant";
    if (elapsed.inHours < 1) return 'Il y a ${elapsed.inMinutes} min';
    final days = _dateOnly(current).difference(_dateOnly(moment)).inDays;
    if (days == 0) return 'Il y a ${elapsed.inHours} h';
    if (days == 1) return 'Hier';
    if (days < 7) return 'Il y a $days jours';
    return date(moment);
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}

/// Joint les morceaux non vides : `[null, 'Cocody', '']` donne `'Cocody'`.
String? joinNonEmpty(Iterable<String?> parts, [String separator = ', ']) {
  final kept = parts
      .whereType<String>()
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty);
  return kept.isEmpty ? null : kept.join(separator);
}

/// Minuscules sans accents, pour une recherche qui ignore « É » contre « e ».
String normalizeForSearch(String value) {
  const from = 'àâäáãåéèêëíìîïóòôöõúùûüçñ';
  const to = 'aaaaaaeeeeiiiiooooouuuucn';
  final buffer = StringBuffer();
  for (final char in value.toLowerCase().split('')) {
    final index = from.indexOf(char);
    buffer.write(index == -1 ? char : to[index]);
  }
  return buffer.toString().trim();
}

/// L'API ecrit le gras des meditations en Markdown : `**texte**`.
final _markdownBold = RegExp(r'\*\*(.+?)\*\*');

/// `**texte**` devient `<strong>texte</strong>`.
String markdownBoldToHtml(String text) => text.replaceAllMapped(
  _markdownBold,
  (match) => '<strong>${match[1]}</strong>',
);

/// Le meme texte sans les marques, pour un partage.
String stripMarkdownBold(String text) =>
    text.replaceAllMapped(_markdownBold, (match) => match[1]!);
