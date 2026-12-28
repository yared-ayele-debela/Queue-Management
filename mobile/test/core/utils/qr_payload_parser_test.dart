import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_queue_mobile/core/utils/qr_payload_parser.dart';

void main() {
  group('QrPayloadParser.extractShopSlug', () {
    test('extracts slug from full HTTP/HTTPS shop URLs', () {
      expect(
        QrPayloadParser.extractShopSlug('http://localhost:5174/s/classic-cuts'),
        'classic-cuts',
      );
      expect(
        QrPayloadParser.extractShopSlug(
          'https://queue.example.com/s/downtown_barbers?ref=poster#top',
        ),
        'downtown_barbers',
      );
    });

    test('extracts slug from relative /s/ paths', () {
      expect(
        QrPayloadParser.extractShopSlug('/s/classic-cuts'),
        'classic-cuts',
      );
      expect(
        QrPayloadParser.extractShopSlug('/s/Clinic-West/'),
        'clinic-west',
      );
    });

    test('accepts bare slugs and normalizes case', () {
      expect(QrPayloadParser.extractShopSlug('Classic-Cuts'), 'classic-cuts');
    });

    test('rejects invalid URLs and malformed strings', () {
      expect(QrPayloadParser.extractShopSlug(''), isNull);
      expect(
        QrPayloadParser.extractShopSlug('https://example.com/not-a-shop/foo'),
        isNull,
      );
      expect(QrPayloadParser.extractShopSlug('not a valid slug!'), isNull);
    });
  });
}
