import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'exceptions.dart';
import 'logger.dart';
import '../../services/user_message_service.dart';

class TokenStorage {
  static const _kAccess = 'access_token';
  static const _kRefresh = 'refresh_token';
  final _storage = const FlutterSecureStorage();

  Future<void> saveTokens(String access, String refresh) async {
    try {
      // Debug info only shown in console during development
      AppLogger.debug('Saving authentication tokens...', 'TokenStorage');
      AppLogger.debug('Access token length: ${access.length}', 'TokenStorage');
      AppLogger.debug('Refresh token length: ${refresh.length}', 'TokenStorage');
      
      // SECURITY: Only show token previews in debug console, never in production logs
      AppLogger.debug(
        'Access token preview: ${access.length > 20 ? access.substring(0, 20) : access.substring(0, access.length ~/ 2)}...',
        'TokenStorage',
      );
      AppLogger.debug(
        'Refresh token preview: ${refresh.length > 20 ? refresh.substring(0, 20) : refresh.substring(0, refresh.length ~/ 2)}...',
        'TokenStorage',
      );

      await _storage.write(key: _kAccess, value: access);
      await _storage.write(key: _kRefresh, value: refresh);

      // Success message for both console and user
      AppLogger.success(
        'Authentication tokens saved successfully',
        'TokenStorage',
        showToUser: true,
        userMessage: UserMessageService.tokenSaveSuccess,
      );
    } catch (e) {
      AppLogger.error(
        'Failed to save authentication tokens',
        'TokenStorage',
        e,
        StackTrace.current,
        true, // Show error to user
        UserMessageService.tokenSaveError,
      );
      throw StorageException('Failed to save tokens', e);
    }
  }

  Future<String?> getAccessToken() async {
    try {
      final token = await _storage.read(key: _kAccess);
      // Debug info only - no sensitive data exposed
      AppLogger.debug(
        'Retrieving access token: ${token != null ? '✅ Found (${token.length} chars)' : '❌ Not found'}',
        'TokenStorage',
      );
      return token;
    } catch (e) {
      AppLogger.error(
        'Failed to retrieve access token from secure storage',
        'TokenStorage',
        e,
        StackTrace.current,
      );
      return null;
    }
  }

  Future<String?> getRefreshToken() async {
    try {
      final token = await _storage.read(key: _kRefresh);
      // Debug info only - no sensitive data exposed
      AppLogger.debug(
        'Retrieving refresh token: ${token != null ? '✅ Found (${token.length} chars)' : '❌ Not found'}',
        'TokenStorage',
      );
      return token;
    } catch (e) {
      AppLogger.error(
        'Failed to retrieve refresh token from secure storage',
        'TokenStorage',
        e,
        StackTrace.current,
      );
      return null;
    }
  }

  // Clear authentication tokens from secure storage
  Future<void> clearTokens() async {
    try {
      AppLogger.debug('Clearing authentication tokens...', 'TokenStorage');
      await _storage.delete(key: _kAccess);
      await _storage.delete(key: _kRefresh);
      
      // Log security event
      AppLogger.security(
        'Authentication tokens cleared from secure storage',
        'TokenStorage',
        showToUser: true,
        userMessage: UserMessageService.logoutSuccess,
      );
    } catch (e) {
      AppLogger.error(
        'Failed to clear authentication tokens from secure storage',
        'TokenStorage',
        e,
        StackTrace.current,
        true, // Show error to user
        UserMessageService.logoutError,
      );
      throw StorageException('Failed to clear tokens', e);
    }
  }

  // For backward compatibility
  Future<void> clear() async => clearTokens();
}
