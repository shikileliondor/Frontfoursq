import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/app_colors.dart';
import 'external_actions.dart';

/// HTML nettoye par le serveur (p, strong, em, listes, titres, citations,
/// liens). Les liens s'ouvrent dans le navigateur.
class HtmlContent extends StatelessWidget {
  const HtmlContent(this.html, {super.key});

  final String html;

  @override
  Widget build(BuildContext context) {
    return HtmlWidget(
      html,
      textStyle: const TextStyle(
        fontSize: 15.5,
        color: AppColors.body,
        height: 1.65,
      ),
      onTapUrl: (url) => ExternalActions.web(url),
    );
  }
}

/// Feuille de partage du systeme.
Future<void> shareText(String text) =>
    SharePlus.instance.share(ShareParams(text: text));

/// Partage direct dans WhatsApp.
Future<bool> shareOnWhatsApp(String text) =>
    ExternalActions.web('https://wa.me/?text=${Uri.encodeComponent(text)}');
