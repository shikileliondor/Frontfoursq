import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursquare_civ/core/formatting/formatters.dart';
import 'package:foursquare_civ/core/presentation/html_content.dart';

void main() {
  test('meditation Markdown bold becomes HTML bold', () {
    expect(
      readingHtml('**Un Dieu qui ne change jamais**\n\nTexte'),
      '<p><strong>Un Dieu qui ne change jamais</strong></p><p>Texte</p>',
    );
  });

  test('share text drops the bold marks', () {
    expect(stripMarkdownBold('**Titre** et suite'), 'Titre et suite');
  });

  test('preview span renders bold parts', () {
    final span = markdownBoldSpan('**Titre** suite');
    final parts = span.children!.cast<TextSpan>();
    expect(parts.first.text, 'Titre');
    expect(parts.first.style?.fontWeight, FontWeight.w700);
    expect(parts.last.text, ' suite');
    expect(markdownBoldSpan('**Titre suite').text, 'Titre suite');
  });
}
