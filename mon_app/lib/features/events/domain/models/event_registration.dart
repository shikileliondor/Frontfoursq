import '../../../../core/network/json.dart';

class EventRegistration {
  const EventRegistration({
    this.enabled = false,
    this.open = false,
    this.deadline,
    this.remaining,
    this.full = false,
    this.version,
    this.fields = const [],
    this.isFromCache = false,
  });

  factory EventRegistration.fromJson(
    Map<String, dynamic> json, {
    required bool isFromCache,
  }) {
    final remaining = int.tryParse(
      readString(json, ['registration_remaining', 'registration_remaining_places', 'remaining_places', 'remaining_slots', 'registration_remaining_slots', 'registration_places_remaining']) ?? '',
    );
    return EventRegistration(
      enabled: json['registration_enabled'] == true || json['registration_open'] == true,
      open: json['registration_open'] == true,
      deadline: readDate(json, ['registration_deadline', 'registration_closes_at']),
      remaining: remaining,
      full: remaining == 0 || json['registration_full'] == true || json['is_full'] == true,
      version: json['registration_form_version'],
      fields: readList(json, 'registration_fields').map(RegistrationField.fromJson).toList(),
      isFromCache: isFromCache,
    );
  }

  final bool enabled;
  final bool open;
  final DateTime? deadline;
  final int? remaining;
  final bool full;
  final Object? version;
  final List<RegistrationField> fields;
  final bool isFromCache;
}

class RegistrationField {
  RegistrationField.fromJson(Map<String, dynamic> json)
    : id = readString(json, ['id', 'uuid']) ?? '',
      label = readString(json, ['label']) ?? 'Réponse',
      type = readString(json, ['type']) ?? 'text',
      required = json['required'] == true,
      options = [
        if (json['options'] case final List options)
          for (final option in options)
            if (option is String)
              option
            else if (option case {'label': final String label})
              label,
      ];

  final String id;
  final String label;
  final String type;
  final bool required;
  final List<String> options;
}
