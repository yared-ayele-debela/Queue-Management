import 'package:flutter/foundation.dart';

class AppConfig {
  const AppConfig._();

  static const String _envApiUrl = String.fromEnvironment('API_URL');
  static const String _envReverbKey = String.fromEnvironment(
    'REVERB_APP_KEY',
    defaultValue: 'vq-local-reverb-key',
  );
  static const String _envReverbHost = String.fromEnvironment('REVERB_HOST');
  static const int _envReverbPort = int.fromEnvironment(
    'REVERB_PORT',
    defaultValue: 8080,
  );
  static const String _envReverbScheme = String.fromEnvironment(
    'REVERB_SCHEME',
    defaultValue: 'http',
  );
  static const String _envPublicWebBaseUrl = String.fromEnvironment(
    'PUBLIC_WEB_BASE_URL',
  );

  static String get _defaultLocalHost {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return '10.0.2.2';
    }
    return 'localhost';
  }

  static String get apiBaseUrl {
    final raw = _envApiUrl.isNotEmpty
        ? _envApiUrl
        : 'http://$_defaultLocalHost:8000/api';
    return raw.replaceAll(RegExp(r'/+$'), '');
  }

  static String get reverbAppKey => _envReverbKey;

  static String get reverbHost =>
      _envReverbHost.isNotEmpty ? _envReverbHost : _defaultLocalHost;

  static int get reverbPort => _envReverbPort;

  static String get reverbScheme => _envReverbScheme;

  static bool get reverbUseTls => reverbScheme.toLowerCase() == 'https';

  static String get publicWebBaseUrl {
    if (_envPublicWebBaseUrl.isNotEmpty) {
      return _envPublicWebBaseUrl.replaceAll(RegExp(r'/+$'), '');
    }
    if (kIsWeb) {
      final base = Uri.base;
      if (base.hasScheme && base.host.isNotEmpty) {
        final portPart = base.hasPort ? ':${base.port}' : '';
        return '${base.scheme}://${base.host}$portPart';
      }
    }
    return 'http://localhost:5174';
  }
}
