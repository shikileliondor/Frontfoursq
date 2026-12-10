import '../../../../core/formatting/formatters.dart';
import '../../../discover/discover.dart';

class Church {
  const Church({
    required this.id,
    required this.name,
    this.districtName,
    this.commune,
    this.quartier,
    this.address,
    this.pastorName,
    this.pastorPhotoUrl,
    this.pastorPhotoThumbUrl,
    this.assistantPastorName,
    this.assistantPastorPhotoUrl,
    this.assistantPastorPhotoThumbUrl,
    this.phone,
    this.whatsapp,
    this.email,
    this.latitude,
    this.longitude,
    this.schedule,
    this.description,
    this.imageUrl,
    this.links = const {},
    this.donationUrl,
    this.leaders = const [],
    this.isRevappPilot = false,
    this.showPolls = false,
    this.showCourses = false,
  });

  final String id;
  final String name;
  final String? districtName;
  final String? commune;
  final String? quartier;
  final String? address;
  final String? pastorName;
  final String? pastorPhotoUrl;

  /// Miniature de la photo (`thumb_url`), pour les petites tailles.
  final String? pastorPhotoThumbUrl;

  /// Pasteur adjoint, facultatif (nom et photo saisis dans le panel).
  final String? assistantPastorName;
  final String? assistantPastorPhotoUrl;
  final String? assistantPastorPhotoThumbUrl;
  final String? phone;
  final String? whatsapp;
  final String? email;
  final double? latitude;
  final double? longitude;
  final String? schedule;
  final String? description;
  final String? imageUrl;

  /// Cle du reseau dans l'API (`facebook`, `tiktok`, `website`…) vers
  /// l'adresse ; l'ecran l'affiche avec le logo correspondant.
  final Map<String, String> links;

  /// Lien de paiement (Wave) saisi dans l'admin, ou `null`.
  final String? donationUrl;

  /// Equipe pastorale publiee, deja triee par l'API.
  final List<Leader> leaders;
  final bool isRevappPilot;
  final bool showPolls;
  final bool showCourses;

  String? get locationLine => joinNonEmpty([quartier, commune]);

  String? get fullAddress => joinNonEmpty([address, quartier, commune]);

  bool get hasDirections =>
      (latitude != null && longitude != null) || fullAddress != null;

  /// « NR » pour « Église Foursquare Niangon Révélation ».
  String get initials {
    final words = name
        .replaceFirst(RegExp(r'^[ÉéEe]glise\s+', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^foursquare\s*', caseSensitive: false), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return 'F';
    if (words.length == 1) return words.first.substring(0, 1).toUpperCase();
    return (words[0].substring(0, 1) + words[1].substring(0, 1)).toUpperCase();
  }

  bool matches(String query) {
    final needle = normalizeForSearch(query);
    if (needle.isEmpty) return true;
    return [name, quartier, commune, districtName, address]
        .whereType<String>()
        .any((field) => normalizeForSearch(field).contains(needle));
  }
}
