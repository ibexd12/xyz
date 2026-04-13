/// Custom exceptions for better error handling
class AuthException implements Exception {
  final String message;
  final AuthErrorType type;
  final dynamic originalError;

  AuthException(this.message, this.type, [this.originalError]);

  @override
  String toString() => 'AuthException: $message (Type: $type)';
}

enum AuthErrorType {
  networkError,
  invalidCredentials,
  userNotFound,
  emailAlreadyExists,
  weakPassword,
  invalidEmail,
  tokenExpired,
  tokenInvalid,
  serverError,
  unknown,
}

class NetworkException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic originalError;

  NetworkException(this.message, [this.statusCode, this.originalError]);

  @override
  String toString() =>
      'NetworkException: $message${statusCode != null ? ' (Status: $statusCode)' : ''}';
}

class StorageException implements Exception {
  final String message;
  final dynamic originalError;

  StorageException(this.message, [this.originalError]);

  @override
  String toString() => 'StorageException: $message';
}

/// Error message utilities
class ErrorMessages {
  static String getNetworkErrorMessage(NetworkException e) {
    switch (e.statusCode) {
      case 401:
        return 'Authentication failed. Please login again.';
      case 403:
        return 'Access denied. You don\'t have permission for this action.';
      case 404:
        return 'Resource not found. Please check your request.';
      case 500:
        return 'Server error. Please try again later.';
      case 502:
      case 503:
      case 504:
        return 'Service temporarily unavailable. Please try again later.';
      default:
        return 'Network error. Please check your connection and try again.';
    }
  }

  static String getAuthErrorMessage(AuthException e) {
    switch (e.type) {
      case AuthErrorType.networkError:
        return 'Network error. Please check your connection.';
      case AuthErrorType.invalidCredentials:
        return 'Invalid email or password. Please try again.';
      case AuthErrorType.userNotFound:
        return 'User not found. Please check your email address.';
      case AuthErrorType.emailAlreadyExists:
        return 'An account with this email already exists.';
      case AuthErrorType.weakPassword:
        return 'Password is too weak. Please choose a stronger password.';
      case AuthErrorType.invalidEmail:
        return 'Please enter a valid email address.';
      case AuthErrorType.tokenExpired:
        return 'Session expired. Please login again.';
      case AuthErrorType.tokenInvalid:
        return 'Invalid session. Please login again.';
      case AuthErrorType.serverError:
        return 'Server error. Please try again later.';
      case AuthErrorType.unknown:
      // ignore: unreachable_switch_default
      default:
        return 'An unexpected error occurred. Please try again.';
    }
  }

  static String getStorageErrorMessage(StorageException e) {
    return 'Storage error: ${e.message}. Please try again.';
  }
}
