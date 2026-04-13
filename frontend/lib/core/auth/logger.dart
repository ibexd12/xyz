import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import '../../services/user_message_service.dart';

/// Secure logging system that separates debug information from user-facing messages
class AppLogger {
  static const String _tag = '[SwiftShare]';
  static final Logger _logger = Logger('SwiftShare');
  static bool _initialized = false;
  
  // Sensitive data patterns to sanitize
  static final List<RegExp> _sensitivePatterns = [
    RegExp(r'Bearer [A-Za-z0-9\-_]+\.[A-Za-z0-9\-_]+\.[A-Za-z0-9\-_]+'), // JWT tokens
    RegExp(r'"access_token"\s*:\s*"[^"]+"'), // Access tokens in JSON
    RegExp(r'"refresh_token"\s*:\s*"[^"]+"'), // Refresh tokens in JSON
    RegExp(r'"password"\s*:\s*"[^"]+"'), // Passwords in JSON
    RegExp(r'"idToken"\s*:\s*"[^"]+"'), // ID tokens in JSON
    RegExp(r'Authorization:\s*Bearer\s+[A-Za-z0-9\-_\.]+'), // Authorization headers
  ];

  /// Initialize the logger with proper configuration
  static void initialize() {
    if (_initialized) return;

    // Configure logging levels based on build mode
    if (kDebugMode) {
      Logger.root.level = Level.ALL;
      Logger.root.onRecord.listen((record) {
        final timestamp = record.time.toIso8601String();
        final level = _getLevelIcon(record.level);
        final logTag = record.loggerName != 'SwiftShare'
            ? '$_tag[${record.loggerName}]'
            : _tag;
        debugPrint('$level $logTag $timestamp: ${record.message}');
        if (record.error != null) {
          debugPrint('$level $logTag Error details: ${record.error}');
        }
        if (record.stackTrace != null) {
          debugPrint('$level $logTag Stack trace: ${record.stackTrace}');
        }
      });
    } else {
      // In production, only log warnings and errors
      Logger.root.level = Level.WARNING;
      Logger.root.onRecord.listen((record) {
        // In production, you might want to send logs to a service
        // For now, we'll use a more production-friendly output
        final timestamp = record.time.toIso8601String();
        final level = _getLevelIcon(record.level);
        final logTag = record.loggerName != 'SwiftShare'
            ? '$_tag[${record.loggerName}]'
            : _tag;
        debugPrint('$level $logTag $timestamp: ${record.message}');
      });
    }

    _initialized = true;
  }

  static String _getLevelIcon(Level level) {
    switch (level) {
      case Level.FINE:
        return '🔍';
      case Level.INFO:
        return 'ℹ️';
      case Level.WARNING:
        return '⚠️';
      case Level.SEVERE:
        return '❌';
      case Level.SHOUT:
        return '🚨';
      default:
        return '📝';
    }
  }

  /// Sanitize sensitive information from log messages
  static String _sanitizeMessage(String message) {
    String sanitized = message;
    for (final pattern in _sensitivePatterns) {
      sanitized = sanitized.replaceAll(pattern, '[REDACTED]');
    }
    return sanitized;
  }

  /// Debug logging - only shows in console during development
  static void debug(String message, String tag, {bool showToUser = false, String? userMessage}) {
    if (kDebugMode) {
      // Show full debug info in console during development
      // Debug print removed
    }
    
    // Optionally show user-friendly message
    if (showToUser && userMessage != null) {
      UserMessageService.showInfo(userMessage);
    }
  }

  /// Info logging - sanitized for production
  static void info(String message, String tag, {bool showToUser = false, String? userMessage}) {
    // Debug print removed
    
    if (showToUser && userMessage != null) {
      UserMessageService.showInfo(userMessage);
    }
  }

  /// Error logging - sanitized for production, with user-friendly messages
  static void error(
    String message,
    String tag, [
    dynamic error,
    StackTrace? stackTrace,
    bool showToUser = false,
    String? userMessage,
  ]) {
    // Debug print removed
    
    if (kDebugMode) {
      // Show full error details in console during development
      if (error != null) {} // Debug print removed
      if (stackTrace != null) {} // Debug print removed
    }
    
    if (showToUser && userMessage != null) {
      UserMessageService.showError(userMessage);
    }
  }

  /// Success logging - with optional user notification
  static void success(String message, String tag, {bool showToUser = false, String? userMessage}) {
    // Debug print removed
    
    if (showToUser && userMessage != null) {
      UserMessageService.showSuccess(userMessage);
    }
  }

  // API logging (for network requests) - only in debug mode
  static void api(String method, String endpoint, [String? tag, Map<String, dynamic>? data]) {
    if (kDebugMode) {
      if (!_initialized) initialize();
      final logger = tag != null ? Logger('SwiftShare.$tag') : _logger;
      logger.fine('🌐 $method $endpoint');
      
      // Log sanitized request data in debug mode
      if (data != null) {
        final sanitizedData = _sanitizeMessage(data.toString());
        logger.fine('📤 Request data: $sanitizedData');
      }
    }
  }

  // API response logging - sanitized
  static void apiResponse(
    String method,
    String endpoint,
    int statusCode, [
    String? tag,
    dynamic responseData,
  ]) {
    if (kDebugMode) {
      if (!_initialized) initialize();
      final logger = tag != null ? Logger('SwiftShare.$tag') : _logger;
      final statusIcon = statusCode >= 200 && statusCode < 300 ? '✅' : '❌';
      logger.fine('$statusIcon $method $endpoint -> $statusCode');
      
      // Log sanitized response data in debug mode
      if (responseData != null) {
        final sanitizedResponse = _sanitizeMessage(responseData.toString());
        logger.fine('📥 Response data: $sanitizedResponse');
      }
    }
  }

  // User action logging - only in debug mode
  static void userAction(String action, [String? tag, bool showToUser = false, String? userMessage]) {
    if (kDebugMode) {
      if (!_initialized) initialize();
      final logger = tag != null ? Logger('SwiftShare.$tag') : _logger;
      logger.fine('👤 User action: $action');
    }
    
    if (showToUser && userMessage != null) {
      UserMessageService.showInfo(userMessage);
    }
  }

  // Performance logging - only in debug mode
  static void performance(String operation, Duration duration, [String? tag]) {
    if (kDebugMode) {
      if (!_initialized) initialize();
      final logger = tag != null ? Logger('SwiftShare.$tag') : _logger;
      logger.fine('⚡ $operation took ${duration.inMilliseconds}ms');
    }
  }
  
  /// Security logging - for sensitive operations
  static void security(String event, String tag, {bool showToUser = false, String? userMessage}) {
    // Always log security events (sanitized)
    _sanitizeMessage(event);
    // Debug print removed
    
    if (showToUser && userMessage != null) {
      UserMessageService.showWarning(userMessage);
    }
  }
}
