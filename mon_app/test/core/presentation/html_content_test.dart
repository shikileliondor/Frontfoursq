import 'package:flutter_test/flutter_test.dart';
import 'package:foursquare_civ/core/presentation/html_content.dart';

void main() {
  group('meditation reading content', () {
    test('turns plain text blocks into spaced HTML paragraphs', () {
      final html = readingHtml(
        'Premier paragraphe.\n\nDeuxième ligne.\nSuite.',
      );

      expect(
        html,
        '<p>Premier paragraphe.</p><p>Deuxième ligne.<br>Suite.</p>',
      );
    });

    test('keeps existing HTML unchanged', () {
      const html = '<h2>Espérance</h2><p>Un texte.</p>';

      expect(readingHtml(html), html);
    });

    test('provides readable styles for paragraphs and quotes', () {
      expect(readingStylesForTag('p'), containsPair('margin', '0 0 16px 0'));
      expect(
        readingStylesForTag('blockquote'),
        containsPair('border-left', '4px solid #B91C1C'),
      );
      expect(readingStylesForTag('h2'), containsPair('font-size', '22px'));
    });
  });
}
