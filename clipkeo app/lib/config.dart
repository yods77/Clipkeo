class AppConfig {
  // Google OAuth Web Client ID is supplied at build time.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  // API Laravel production (Vercel).
  // Untuk development lokal, override dengan --dart-define=API_BASE_URL=http://IP-LAPTOP:8000/api
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://clipkeo-demo.vercel.app/api',
  );

  // Base URL tanpa /api untuk URL aset lokal/relatif.
  static const String rawBaseUrl = String.fromEnvironment(
    'APP_BASE_URL',
    defaultValue: 'https://clipkeo-demo.vercel.app',
  );

  // Dipakai oleh seluruh service Flutter.
  static const String baseUrl = apiBaseUrl;

  // URL Video Tutorial
  static const String videoTutorialUrl =
      'https://res.cloudinary.com/daopl1ji6/video/upload/v1770652956/tutorial_analytics_ifwcu9.mp4';

  // Normalisasi URL gambar:
  // - URL Cloudinary/HTTPS eksternal dipertahankan.
  // - URL lokal lama diarahkan ke domain hosting.
  // - Path relatif diarahkan ke domain hosting.
  static String fixImageUrl(String? url) {
    if (url == null || url.trim().isEmpty) return '';

    final value = url.trim().replaceAll(r'\\', '/');
    final uri = Uri.tryParse(value);

    if (uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty) {
      const localHosts = {
        'localhost',
        '127.0.0.1',
        'clipsquad.test',
        '192.168.1.102',
        '192.168.1.110',
        '192.168.18.3',
      };

      if (localHosts.contains(uri.host.toLowerCase())) {
        final productionUri = Uri.parse(rawBaseUrl);
        return Uri(
          scheme: productionUri.scheme,
          host: productionUri.host,
          port: productionUri.hasPort ? productionUri.port : null,
          path: uri.path,
          query: uri.hasQuery ? uri.query : null,
          fragment: uri.hasFragment ? uri.fragment : null,
        ).toString();
      }

      // Cloudinary dan URL HTTPS eksternal tidak diubah.
      return uri.toString();
    }

    final relativePath = value.replaceFirst(RegExp(r'^/+'), '');

    if (relativePath.startsWith('storage/')) {
      return '$rawBaseUrl/$relativePath';
    }

    return '$rawBaseUrl/storage/$relativePath';
  }
}
