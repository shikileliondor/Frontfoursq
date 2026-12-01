import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/app_colors.dart';
import '../formatting/formatters.dart';
import 'external_actions.dart';

/// HTML nettoye par le serveur (p, strong, em, listes, titres, citations,
/// liens). Les liens s'ouvrent dans le navigateur.
class HtmlContent extends StatelessWidget {
  const HtmlContent(this.html, {this.readingMode = false, super.key});

  final String html;
  final bool readingMode;

  @override
  Widget build(BuildContext context) {
    return HtmlWidget(
      readingMode ? readingHtml(html) : markdownBoldToHtml(html),
      textStyle: TextStyle(
        fontSize: readingMode ? 16 : 15.5,
        color: AppColors.body,
        height: readingMode ? 1.75 : 1.65,
      ),
      customStylesBuilder: readingMode
          ? (element) => readingStylesForTag(element.localName)
          : null,
      onTapUrl: (url) => ExternalActions.web(url),
    );
  }
}

/// Conserve le HTML fourni par l'API et transforme un texte brut en vrais
/// paragraphes pour eviter un bloc compact dans le mode lecture.
String readingHtml(String source) {
  final value = source.trim();
  if (value.isEmpty) return value;
  if (RegExp(r'<\/?[a-z][^>]*>', caseSensitive: false).hasMatch(value)) {
    return markdownBoldToHtml(value);
  }

  const escape = HtmlEscape();
  return value
      .split(RegExp(r'\r?\n\s*\r?\n'))
      .map(
        (block) =>
            markdownBoldToHtml(
              escape.convert(block.trim()),
            ).replaceAll(RegExp(r'\r?\n'), '<br>'),
      )
      .where((block) => block.isNotEmpty)
      .map((block) => '<p>$block</p>')
      .join();
}

Map<String, String>? readingStylesForTag(String? tag) => switch (tag) {
  'p' => const {'margin': '0 0 16px 0'},
  'h1' => const {
    'font-size': '24px',
    'font-weight': '800',
    'line-height': '1.3',
    'margin': '24px 0 12px 0',
  },
  'h2' => const {
    'font-size': '22px',
    'font-weight': '800',
    'line-height': '1.35',
    'margin': '22px 0 10px 0',
  },
  'h3' || 'h4' || 'h5' || 'h6' => const {
    'font-size': '18px',
    'font-weight': '800',
    'line-height': '1.4',
    'margin': '20px 0 8px 0',
  },
  'ul' || 'ol' => const {'margin': '4px 0 18px 0', 'padding-left': '24px'},
  'li' => const {'margin': '0 0 8px 0'},
  'blockquote' => const {
    'border-left': '4px solid #B91C1C',
    'background-color': '#FEF2F2',
    'padding': '12px 14px',
    'margin': '18px 0',
    'font-style': 'italic',
  },
  'a' => const {'color': '#B91C1C', 'text-decoration': 'underline'},
  'strong' || 'b' => const {'font-weight': '800'},
  _ => null,
};

/// Feuille de partage du systeme.
Future<void> shareText(String text) =>
    SharePlus.instance.share(ShareParams(text: text));

/// Partage direct dans WhatsApp.
Future<bool> shareOnWhatsApp(String text) =>
    ExternalActions.web('https://wa.me/?text=${Uri.encodeComponent(text)}');

/// Apercu en texte simple : le gras Markdown (`**texte**`) devient du vrai
/// gras. Marques non appariees : texte affiche sans les marques.
TextSpan markdownBoldSpan(String text) {
  final parts = text.split('**');
  if (parts.length.isEven) return TextSpan(text: text.replaceAll('**', ''));
  return TextSpan(
    children: [
      for (var i = 0; i < parts.length; i++)
        if (parts[i].isNotEmpty)
          TextSpan(
            text: parts[i],
            style: i.isOdd ? const TextStyle(fontWeight: FontWeight.w700) : null,
          ),
    ],
  );
}
