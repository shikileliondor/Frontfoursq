import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Ouvre le telephone, WhatsApp, les cartes ou le navigateur.
abstract final class ExternalActions {
  static Future<bool> call(String phone) =>
      _open(Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), '')));

  /// Les numeros ivoiriens a 10 chiffres recoivent l'indicatif 225.
  static Future<bool> whatsApp(String phone) {
    var digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('00')) digits = digits.substring(2);
    if (digits.length == 10) digits = '225$digits';
    return _open(Uri.parse('https://wa.me/$digits'));
  }

  /// Ouvre le sélecteur WhatsApp avec un message déjà préparé.
  static Future<bool> shareToWhatsApp(String message) =>
      _open(Uri.https('wa.me', '/', {'text': message}));

  static Future<bool> directions({
    double? latitude,
    double? longitude,
    String? query,
  }) {
    final target = latitude != null && longitude != null
        ? '$latitude,$longitude'
        : query;
    if (target == null) return Future.value(false);
    return _open(
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': target,
      }),
    );
  }

  static Future<bool> email(String address) =>
      _open(Uri(scheme: 'mailto', path: address));

  static Future<bool> web(String url) {
    final uri = Uri.tryParse(url.startsWith('http') ? url : 'https://$url');
    return uri == null ? Future.value(false) : _open(uri);
  }

  static Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

/// Lance l'action et previent si aucune application ne peut la prendre.
Future<void> openExternal(
  BuildContext context,
  Future<bool> Function() action,
) async {
  final opened = await action();
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Impossible d'ouvrir cette application.")),
    );
  }
}
