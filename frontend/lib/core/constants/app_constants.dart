/// Application wide constants and dynamic backend endpoint config for Sports Analyzer AI.
class AppConstants {
  static const String appName = 'Sports Analyzer AI';
  static const String appVersion = '1.0.0';

  // Default network settings (configurable at runtime for mobile LAN / emulator / cloud)
  static const String defaultHost = '127.0.0.1';
  static const int defaultPort = 8000;
  static const String baseApiUrl = 'http://$defaultHost:$defaultPort/api';
  static const String baseWsUrl = 'ws://$defaultHost:$defaultPort/api/analysis/ws/live';
  static const String mjpegStreamUrl = 'http://$defaultHost:$defaultPort/api/analysis/feed/mjpeg';

  // Runtime mutable server origin (e.g., "http://192.168.1.10:8000")
  static String _serverOrigin = 'http://$defaultHost:$defaultPort';

  static String get serverOrigin => _serverOrigin;
  static String get apiBaseUrl => '$_serverOrigin/api';
  static String get wsLiveUrl {
    final wsOrigin = _serverOrigin.startsWith('https://')
        ? _serverOrigin.replaceFirst('https://', 'wss://')
        : _serverOrigin.replaceFirst('http://', 'ws://');
    return '$wsOrigin/api/analysis/ws/live';
  }
  static String get mjpegLiveUrl => '$_serverOrigin/api/analysis/feed/mjpeg';

  /// Accepts inputs like "192.168.1.5", "192.168.1.5:8000", "http://10.0.2.2:8000",
  /// or "https://my-tunnel.example.com" and normalizes to a clean origin without trailing slash.
  static String normalizeOrigin(String input) {
    var trimmed = input.trim();
    if (trimmed.isEmpty) {
      return 'http://$defaultHost:$defaultPort';
    }
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      trimmed = 'http://$trimmed';
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (trimmed.endsWith('/api')) {
      trimmed = trimmed.substring(0, trimmed.length - 4);
    }
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.scheme.isNotEmpty && uri.host.isNotEmpty) {
      final hasPort = uri.hasPort;
      final shouldAddDefaultPort = !hasPort && uri.scheme == 'http' && !uri.host.contains('.trycloudflare') && !uri.host.contains('ngrok');
      if (hasPort) {
        return '${uri.scheme}://${uri.host}:${uri.port}';
      }
      return shouldAddDefaultPort
          ? '${uri.scheme}://${uri.host}:$defaultPort'
          : '${uri.scheme}://${uri.host}';
    }
    return trimmed;
  }

  static void setServerOrigin(String input) {
    _serverOrigin = normalizeOrigin(input);
  }

  // Sports identifiers
  static const String sportVolleyball = 'volleyball';
  static const String sportKabaddi = 'kabaddi';
  static const String sportKhoKho = 'kho_kho';

  static const List<String> supportedSports = [
    sportVolleyball,
    sportKabaddi,
    sportKhoKho,
  ];

  // Refresh intervals
  static const int telemetryPollingIntervalMs = 33; // ~30 fps
  static const int statusCheckIntervalSec = 2;
}
