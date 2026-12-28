/// Extracts a shop slug from scanned QR code payloads or user-entered shop links.
///
/// Accepts:
/// - Full URLs: `https://queue.app/s/classic-cuts`, `http://localhost:5174/s/classic-cuts?foo=bar`
/// - Relative paths: `/s/classic-cuts`
/// - Bare slugs: `classic-cuts`
class QrPayloadParser {
  const QrPayloadParser._();

  static final RegExp _slugPattern = RegExp(r'^[a-z0-9][a-z0-9_-]{1,79}$');

  static String? extractShopSlug(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // Relative /s/<slug>
    if (trimmed.startsWith('/s/')) {
      final segment = trimmed.substring(3).split(RegExp(r'[/?#]')).first;
      return _validateSlug(segment);
    }

    // Full URI containing /s/<slug>
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.hasScheme) {
      final segments = uri.pathSegments;
      final idx = segments.indexOf('s');
      if (idx != -1 && idx + 1 < segments.length) {
        return _validateSlug(segments[idx + 1]);
      }
      return null;
    }

    // Bare slug
    return _validateSlug(trimmed);
  }

  static String? _validateSlug(String candidate) {
    final normalized = candidate.trim().toLowerCase();
    if (_slugPattern.hasMatch(normalized)) {
      return normalized;
    }
    return null;
  }
}
