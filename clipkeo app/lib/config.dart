class AppConfig {
  // Set this to the OAuth 2.0 Web Client ID using --dart-define.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  // Production API and website are the default. Override these at build time
  // for local development without editing source code:
  // --dart-define=CLIPKEO_API_BASE_URL=http://192.168.18.3:8000/api
  // --dart-define=CLIPKEO_WEB_BASE_URL=http://192.168.18.3:8000
  static const String baseUrl = String.fromEnvironment(
    'CLIPKEO_API_BASE_URL',
    defaultValue: 'https://clipkeo-demo.vercel.app/api',
  );

  static const String apiBaseUrl = baseUrl;

  static const String rawBaseUrl = String.fromEnvironment(
    'CLIPKEO_WEB_BASE_URL',
    defaultValue: 'https://clipkeo-demo.vercel.app',
  );

  // URL Video Tutorial
  static const String videoTutorialUrl =
      'https://res.cloudinary.com/daopl1ji6/video/upload/v1770652956/tutorial_analytics_ifwcu9.mp4';

  // Convert legacy local-storage URLs to the configured website host while
  // leaving external URLs (for example Cloudinary) untouched.
  static String fixImageUrl(String? url) {
    if (url == null || url.trim().isEmpty) return '';

    final value = url.trim().replaceAll(r'\', '/');

    if (value.startsWith('http://') || value.startsWith('https://')) {
      final uri = Uri.tryParse(value);
      if (uri == null) return '';

      const localHosts = {
        'localhost',
        '127.0.0.1',
        'clipsquad.test',
        '192.168.1.102',
        '192.168.1.110',
        '192.168.18.3',
      };

      if (localHosts.contains(uri.host.toLowerCase())) {
        final website = Uri.parse(rawBaseUrl);
        return uri
            .replace(
              scheme: website.scheme,
              host: website.host,
              port: website.hasPort ? website.port : null,
            )
            .toString();
      }

      return uri.toString();
    }

    final path = value.replaceFirst(RegExp(r'^/+'), '');

    if (path.startsWith('storage/')) {
      return '$rawBaseUrl/$path';
    }

    return '$rawBaseUrl/storage/$path';
  }
}
