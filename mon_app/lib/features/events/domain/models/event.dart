import '../../../../core/domain/scope.dart';
import '../../../../core/formatting/formatters.dart';
import 'event_registration.dart';

enum EventTiming { upcoming, ongoing, past }

class Event {
  const Event({
    required this.id,
    required this.title,
    this.description,
    this.scope,
    this.organizer,
    this.startAt,
    this.endAt,
    this.timing = EventTiming.upcoming,
    this.venueName,
    this.address,
    this.commune,
    this.latitude,
    this.longitude,
    this.contactPhone,
    this.whatsapp,
    this.coverUrl,
    this.registration = const EventRegistration(),
  });

  final String id;
  final String title;
  final String? description;
  final Scope? scope;
  final String? organizer;
  final DateTime? startAt;
  final DateTime? endAt;
  final EventTiming timing;
  final String? venueName;
  final String? address;
  final String? commune;
  final double? latitude;
  final double? longitude;
  final String? contactPhone;
  final String? whatsapp;
  final String? coverUrl;
  final EventRegistration registration;

  String? get place => joinNonEmpty([venueName, commune]);

  String? get fullAddress => joinNonEmpty([venueName, address, commune]);

  /// « 12 – 16 août 2026 · 18h00 », sans heure pour un evenement sur la journee.
  String get when {
    final start = startAt;
    if (start == null) return 'Date à confirmer';
    final range = FrenchDates.range(start, endAt);
    if (FrenchDates.isAllDay(start, endAt)) return range;
    return '$range · ${FrenchDates.time(start)}';
  }
}
