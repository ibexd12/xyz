import 'package:http/http.dart' as http;
import 'dart:convert';

class Env {
  // Environment configuration
  static const bool isProduction = false; // Change to true for production

  // Production URL
  static const String productionUrl = 'https://your-api.com';

  // Development port
  static const int devPort = 5209;

  // FALLBACK IP: Used only if backend is unreachable
  // The app will automatically fetch the IP from backend on startup
  // Set this to your backend PC's IP as a fallback
  static const String? fallbackIp = '192.168.18.60';

  // Cache for the detected IP address
  static String? _cachedBackendIp;
  static String? _cachedBaseUrl;

  // Your Web OAuth client id from Google Cloud Console (NOT Android ID)
  static const googleWebClientId =
      '447604400321-qs90gl3sm3tucu8nebm4h0ro5d3ar3fk.apps.googleusercontent.com';

  // API configuration
  static const int connectTimeout = 60; // seconds
  static const int receiveTimeout = 60; // seconds

  /// Fetch backend IP from the server itself
  static Future<String> _fetchBackendIp() async {
    // Try fallback IP first
    if (fallbackIp != null && fallbackIp!.isNotEmpty) {
      try {
        print('🔍 Fetching backend IP from: http://$fallbackIp:$devPort/api/server/config');
        final response = await http
            .get(Uri.parse('http://$fallbackIp:$devPort/api/server/config'))
            .timeout(const Duration(seconds: 5));

        if (response.statusCode == 200) {
          final config = json.decode(response.body);
          final data = (config is Map && config['data'] is Map) ? config['data'] : config;
          final backendIp = (data['ip'] ?? '').toString();
          final baseUrl = (data['baseUrl'] ?? '').toString();
          
          _cachedBackendIp = backendIp;
          _cachedBaseUrl = baseUrl;
          
          print('✅ Backend IP fetched: $backendIp');
          print('🌐 Backend URL: $baseUrl');
          return backendIp;
        }
      } catch (e) {
        print('⚠️  Failed to fetch from fallback IP: $e');
      }
    }

    // Try common local IPs if fallback didn't work
    final commonIps = [
      // Emulator special host
      '10.0.2.2',
      // Device localhost via adb reverse
      '127.0.0.1',
      'localhost',
      // Generic gateways
      '192.168.1.1',
      '192.168.0.1',
      '10.0.0.1',
    ];
    for (final ip in commonIps) {
      try {
        print('🔍 Trying to fetch backend IP from: http://$ip:$devPort/api/server/config');
        final response = await http
            .get(Uri.parse('http://$ip:$devPort/api/server/config'))
            .timeout(const Duration(seconds: 3));

        if (response.statusCode == 200) {
          final config = json.decode(response.body);
          final data = (config is Map && config['data'] is Map) ? config['data'] : config;
          final backendIp = (data['ip'] ?? '').toString();
          final baseUrl = (data['baseUrl'] ?? '').toString();
          
          _cachedBackendIp = backendIp;
          _cachedBaseUrl = baseUrl;
          
          print('✅ Backend IP fetched: $backendIp');
          print('🌐 Backend URL: $baseUrl');
          return backendIp;
        }
      } catch (e) {
        // Continue to next IP
      }
    }

    // Ultimate fallback
    print('⚠️  Could not fetch backend IP, using fallback: $fallbackIp');
    return fallbackIp ?? 'localhost';
  }

  /// Get the local IP address dynamically
  static Future<String> getLocalIpAddress() async {
    // Return cached IP if available
    if (_cachedBackendIp != null) {
      return _cachedBackendIp!;
    }

    print('🔍 Fetching backend IP from server...');

    try {
      final ip = await _fetchBackendIp();
      _cachedBackendIp = ip;
      return ip;
    } catch (e) {
      print('❌ Error fetching backend IP: $e');
      // Fallback to configured IP or localhost
      _cachedBackendIp = fallbackIp ?? 'localhost';
      return _cachedBackendIp!;
    }
  }

  /// Get base URL (synchronous - uses cached IP or fallback)
  static String get baseUrl {
    if (isProduction) {
      return productionUrl;
    }

    // Use cached base URL if available
    if (_cachedBaseUrl != null) {
      return _cachedBaseUrl!;
    }

    // Use cached IP if available, otherwise use fallback
    final ip = _cachedBackendIp ?? fallbackIp ?? 'localhost';
    return 'http://$ip:$devPort';
  }

  /// Get base URL asynchronously with dynamic IP detection
  static Future<String> getBaseUrl() async {
    if (isProduction) {
      return productionUrl;
    }

    // Return cached if available
    if (_cachedBaseUrl != null) {
      return _cachedBaseUrl!;
    }

    final ip = await getLocalIpAddress();
    final url = 'http://$ip:$devPort';
    _cachedBaseUrl = url;
    return url;
  }

  /// Get full API URL (synchronous)
  static String get apiUrl => '$baseUrl/api';

  /// Get full API URL asynchronously with dynamic IP detection
  static Future<String> getApiUrl() async {
    final base = await getBaseUrl();
    return '$base/api';
  }

  /// Initialize the environment (call this at app startup)
  static Future<void> initialize() async {
    if (!isProduction) {
      print('🚀 Initializing Env: Fetching backend IP...');
      await getLocalIpAddress();
      print('✅ Env initialized with backend URL: ${_cachedBaseUrl ?? baseUrl}');
    }
  }

  /// Clear cached IP (useful for testing or network changes)
  static void clearCache() {
    _cachedBackendIp = null;
    _cachedBaseUrl = null;
    print('🧹 Env cache cleared');
  }
}
