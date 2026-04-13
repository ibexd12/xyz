import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../../../core/auth/token_storage.dart';
import '../../../../../core/auth/api_client.dart';
import '../../../../../core/auth/logger.dart';
// ignore: unused_import
import '../../../../user_dashboard/data/datasources/user_message_service.dart';

/// Comprehensive token lifecycle management service
/// Handles automatic token refresh, session timeout, and token validation
class TokenLifecycleService {
  final TokenStorage _tokenStorage;
  final ApiClient _apiClient;

  // Session management
  Timer? _sessionTimer;
  Timer? _refreshTimer;
  DateTime? _lastActivity;

  // Configuration
  static const Duration _sessionTimeout = Duration(
    minutes: 30,
  ); // 30 minutes of inactivity
  static const Duration _refreshCheckInterval = Duration(
    minutes: 5,
  ); // Check every 5 minutes
  static const Duration _tokenRefreshThreshold = Duration(
    minutes: 10,
  ); // Refresh if expires in 10 minutes

  // Callbacks
  VoidCallback? _onSessionExpired;
  VoidCallback? _onTokenRefreshed;

  TokenLifecycleService(this._tokenStorage, this._apiClient);

  /// Initialize the token lifecycle service
  void initialize({
    VoidCallback? onSessionExpired,
    VoidCallback? onTokenRefreshed,
  }) {
    _onSessionExpired = onSessionExpired;
    _onTokenRefreshed = onTokenRefreshed;

    _startSessionMonitoring();
    _startTokenRefreshMonitoring();

    AppLogger.debug('Token lifecycle service initialized', 'TokenLifecycle');
  }

  /// Start monitoring user session for inactivity
  void _startSessionMonitoring() {
    _updateLastActivity();

    _sessionTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      _checkSessionTimeout();
    });

    AppLogger.debug('Session monitoring started', 'TokenLifecycle');
  }

  /// Start monitoring tokens for automatic refresh
  void _startTokenRefreshMonitoring() {
    _refreshTimer = Timer.periodic(_refreshCheckInterval, (timer) {
      _checkAndRefreshTokens();
    });

    AppLogger.debug('Token refresh monitoring started', 'TokenLifecycle');
  }

  /// Update last activity timestamp
  void updateActivity() {
    _updateLastActivity();
  }

  void _updateLastActivity() {
    _lastActivity = DateTime.now();
    AppLogger.debug('User activity updated', 'TokenLifecycle');
  }

  /// Check if session has timed out due to inactivity
  void _checkSessionTimeout() {
    if (_lastActivity == null) return;

    final timeSinceLastActivity = DateTime.now().difference(_lastActivity!);

    if (timeSinceLastActivity >= _sessionTimeout) {
      AppLogger.security(
        'Session expired due to inactivity',
        'TokenLifecycle',
        showToUser: true,
        userMessage:
            'Your session has expired due to inactivity. Please log in again.',
      );

      _handleSessionExpiry();
    }
  }

  /// Check tokens and refresh if needed
  Future<void> _checkAndRefreshTokens() async {
    try {
      final accessToken = await _tokenStorage.getAccessToken();
      if (accessToken == null) {
        AppLogger.debug(
          'No access token found, skipping refresh check',
          'TokenLifecycle',
        );
        return;
      }

      if (_shouldRefreshToken(accessToken)) {
        AppLogger.debug(
          'Token needs refresh, attempting automatic refresh',
          'TokenLifecycle',
        );

        final refreshed = await _performTokenRefresh();
        if (refreshed) {
          AppLogger.success('Token automatically refreshed', 'TokenLifecycle');
          _onTokenRefreshed?.call();
        } else {
          AppLogger.error(
            'Automatic token refresh failed',
            'TokenLifecycle',
            null,
            StackTrace.current,
            true,
            'Session expired. Please log in again.',
          );
          _handleSessionExpiry();
        }
      }
    } catch (e) {
      AppLogger.error(
        'Error during token refresh check',
        'TokenLifecycle',
        e,
        StackTrace.current,
      );
    }
  }

  /// Check if token should be refreshed based on expiration time
  bool _shouldRefreshToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return true;

      final decoded = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final data = json.decode(decoded);
      final exp = data['exp'] as int?;

      if (exp == null) return true;

      final expirationTime = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
      final timeUntilExpiry = expirationTime.difference(DateTime.now());

      // Refresh if token expires within the threshold
      return timeUntilExpiry <= _tokenRefreshThreshold;
    } catch (e) {
      AppLogger.error(
        'Error checking token expiration',
        'TokenLifecycle',
        e,
        StackTrace.current,
      );
      return true; // Assume expired if we can't parse
    }
  }

  /// Perform token refresh with retry logic
  Future<bool> _performTokenRefresh() async {
    const maxRetries = 3;
    const retryDelay = Duration(seconds: 2);

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        final refreshToken = await _tokenStorage.getRefreshToken();
        if (refreshToken == null) {
          AppLogger.error(
            'No refresh token available for refresh attempt',
            'TokenLifecycle',
            null,
            StackTrace.current,
          );
          return false;
        }

        AppLogger.debug(
          'Token refresh attempt $attempt/$maxRetries',
          'TokenLifecycle',
        );

        final response = await _apiClient.dio.post(
          '/auth/refresh-token',
          data: {'refreshToken': refreshToken},
        );

        if (response.statusCode == 200 && response.data['success'] == true) {
          final newAccessToken = response.data['accessToken'] as String?;
          final newRefreshToken = response.data['refreshToken'] as String?;

          if (newAccessToken != null) {
            await _tokenStorage.saveTokens(
              newAccessToken,
              newRefreshToken ?? refreshToken,
            );

            AppLogger.success(
              'Token refresh successful on attempt $attempt',
              'TokenLifecycle',
            );
            return true;
          }
        }

        AppLogger.debug(
          'Token refresh attempt $attempt failed: ${response.data}',
          'TokenLifecycle',
        );
      } catch (e) {
        AppLogger.error(
          'Token refresh attempt $attempt error',
          'TokenLifecycle',
          e,
          StackTrace.current,
        );

        if (attempt < maxRetries) {
          AppLogger.debug(
            'Retrying token refresh in ${retryDelay.inSeconds} seconds...',
            'TokenLifecycle',
          );
          await Future.delayed(retryDelay);
        }
      }
    }

    AppLogger.error(
      'Token refresh failed after $maxRetries attempts',
      'TokenLifecycle',
      null,
      StackTrace.current,
    );
    return false;
  }

  /// Handle session expiry
  void _handleSessionExpiry() {
    AppLogger.security(
      'Handling session expiry - clearing tokens and notifying app',
      'TokenLifecycle',
    );

    // Clear tokens
    _tokenStorage.clear();

    // Stop timers
    _sessionTimer?.cancel();
    _refreshTimer?.cancel();

    // Notify app
    _onSessionExpired?.call();
  }

  /// Manually refresh tokens (can be called by app)
  Future<bool> refreshTokensManually() async {
    AppLogger.debug('Manual token refresh requested', 'TokenLifecycle');
    return await _performTokenRefresh();
  }

  /// Check if current session is valid
  Future<bool> isSessionValid() async {
    try {
      final accessToken = await _tokenStorage.getAccessToken();
      if (accessToken == null) return false;

      // Check if token is expired
      if (_isTokenExpired(accessToken)) {
        AppLogger.debug('Access token is expired', 'TokenLifecycle');
        return false;
      }

      // Check session timeout
      if (_lastActivity != null) {
        final timeSinceLastActivity = DateTime.now().difference(_lastActivity!);
        if (timeSinceLastActivity >= _sessionTimeout) {
          AppLogger.debug(
            'Session timed out due to inactivity',
            'TokenLifecycle',
          );
          return false;
        }
      }

      return true;
    } catch (e) {
      AppLogger.error(
        'Error checking session validity',
        'TokenLifecycle',
        e,
        StackTrace.current,
      );
      return false;
    }
  }

  /// Check if token is expired
  bool _isTokenExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return true;

      final decoded = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final data = json.decode(decoded);
      final exp = data['exp'] as int?;

      if (exp == null) return true;

      return DateTime.now().isAfter(
        DateTime.fromMillisecondsSinceEpoch(exp * 1000),
      );
    } catch (e) {
      AppLogger.error(
        'Error parsing token expiration',
        'TokenLifecycle',
        e,
        StackTrace.current,
      );
      return true; // Assume expired if we can't parse
    }
  }

  /// Get time until token expires
  Future<Duration?> getTimeUntilTokenExpiry() async {
    try {
      final accessToken = await _tokenStorage.getAccessToken();
      if (accessToken == null) return null;

      final parts = accessToken.split('.');
      if (parts.length < 2) return null;

      final decoded = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final data = json.decode(decoded);
      final exp = data['exp'] as int?;

      if (exp == null) return null;

      final expirationTime = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
      final timeUntilExpiry = expirationTime.difference(DateTime.now());

      return timeUntilExpiry.isNegative ? Duration.zero : timeUntilExpiry;
    } catch (e) {
      AppLogger.error(
        'Error calculating time until token expiry',
        'TokenLifecycle',
        e,
        StackTrace.current,
      );
      return null;
    }
  }

  /// Dispose of the service
  void dispose() {
    _sessionTimer?.cancel();
    _refreshTimer?.cancel();

    AppLogger.debug('Token lifecycle service disposed', 'TokenLifecycle');
  }
}
