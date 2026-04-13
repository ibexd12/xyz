import 'package:dio/dio.dart';
import 'dart:convert';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'env.dart';
import 'token_storage.dart';
// ignore: unused_import
import 'exceptions.dart';
import 'logger.dart';
import '../../services/user_message_service.dart';
import '../../services/token_lifecycle_service.dart';

class ApiClient {
  final Dio dio;
  final TokenStorage _tokens;
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();
  String? _cachedDeviceName;
  String? _cachedUserAgent;

  // Cache for device information
  Map<String, dynamic>? _cachedDeviceInfo;

  // Token lifecycle service
  TokenLifecycleService? _tokenLifecycleService;

  ApiClient(this._tokens)
    : dio = Dio(
        BaseOptions(
          baseUrl: Env.apiUrl,
          connectTimeout: Duration(seconds: Env.connectTimeout),
          receiveTimeout: Duration(seconds: Env.receiveTimeout),
        ),
      ) {
    _setupInterceptors();
    _initializeTokenLifecycleService();
  }

  /// Initialize token lifecycle service
  void _initializeTokenLifecycleService() {
    _tokenLifecycleService = TokenLifecycleService(_tokens, this);
    _tokenLifecycleService!.initialize(
      onSessionExpired: () {
        AppLogger.security(
          'Session expired - user will be logged out',
          'API',
          showToUser: true,
          userMessage: 'Your session has expired. Please log in again.',
        );
        // The auth provider will handle the actual logout
      },
      onTokenRefreshed: () {
        AppLogger.success('Token automatically refreshed', 'API');
      },
    );
  }

  /// Setup request/response interceptors with basic device headers
  void _setupInterceptors() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Update user activity for session management
          _tokenLifecycleService?.updateActivity();

          // Add authentication token
          final access = await _tokens.getAccessToken();
          if (access != null) {
            options.headers['Authorization'] = 'Bearer $access';
          }

          // Add basic device information headers
          try {
            final deviceName = await _getAndroidDeviceName();
            final userAgent = await _getAndroidUserAgent();

            options.headers['X-Device-Name'] = deviceName;
            options.headers['User-Agent'] = userAgent;

            AppLogger.debug(
              'Added device headers - Device: $deviceName, UA: $userAgent',
              'API',
            );
          } catch (e) {
            AppLogger.error(
              'Failed to add device headers',
              'API',
              e,
              StackTrace.current,
            );
            // Fallback headers
            options.headers['X-Device-Name'] = 'Android Device';
            options.headers['User-Agent'] = 'SwiftShare Android App';
          }

          return handler.next(options);
        },
        onError: (e, handler) async {
          if (e.response?.statusCode == 401) {
            AppLogger.debug(
              'Received 401 error, attempting token refresh',
              'API',
            );

            // Try to refresh token using the lifecycle service
            bool refreshed = false;
            if (_tokenLifecycleService != null) {
              refreshed = await _tokenLifecycleService!.refreshTokensManually();
            } else {
              // Fallback to old method if service not available
              refreshed = await _refreshToken();
            }

            if (refreshed) {
              final access = await _tokens.getAccessToken();
              final req = e.requestOptions;
              req.headers['Authorization'] = 'Bearer $access';

              // Re-add device headers for retry
              try {
                final deviceName = await _getAndroidDeviceName();
                final userAgent = await _getAndroidUserAgent();
                req.headers['X-Device-Name'] = deviceName;
                req.headers['User-Agent'] = userAgent;
              } catch (deviceError) {
                AppLogger.error(
                  'Failed to re-add device headers on retry',
                  'API',
                  deviceError,
                  StackTrace.current,
                );
                req.headers['X-Device-Name'] = 'Android Device';
                req.headers['User-Agent'] = 'SwiftShare Android App';
              }

              AppLogger.success('Request retried with refreshed token', 'API');
              return handler.resolve(await dio.fetch(req));
            } else {
              AppLogger.error(
                'Token refresh failed, request will fail with 401',
                'API',
                null,
                StackTrace.current,
                true,
                'Session expired. Please log in again.',
              );
            }
          }
          return handler.next(e);
        },
      ),
    );
  }

  /// Get Android device name with actual model (e.g., "Vivo V23", "Samsung Galaxy S21")
  Future<String> _getAndroidDeviceName() async {
    if (_cachedDeviceName != null) {
      return _cachedDeviceName!;
    }

    try {
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;

        // Get manufacturer and model
        String manufacturer = androidInfo.manufacturer;
        String model = androidInfo.model;

        // Clean up manufacturer name
        manufacturer = _capitalizeFirst(manufacturer);

        // Remove manufacturer from model if it's already included
        if (model.toLowerCase().startsWith(manufacturer.toLowerCase())) {
          model = model.substring(manufacturer.length).trim();
        }

        // Format: "Vivo V23", "Samsung Galaxy S21", "OnePlus 9 Pro"
        final deviceName = '$manufacturer $model'.trim();

        _cachedDeviceName = deviceName;
        AppLogger.debug('Android device detected: $deviceName', 'DeviceInfo');
        return deviceName;
      } else {
        // Fallback for non-Android (though this should be Android-only)
        _cachedDeviceName = 'Android Device';
        return _cachedDeviceName!;
      }
    } catch (e) {
      AppLogger.error(
        'Failed to get Android device info',
        'DeviceInfo',
        e,
        StackTrace.current,
      );
      _cachedDeviceName = 'Android Device';
      return _cachedDeviceName!;
    }
  }

  /// Get Android User-Agent string with device details
  Future<String> _getAndroidUserAgent() async {
    if (_cachedUserAgent != null) {
      return _cachedUserAgent!;
    }

    try {
      final deviceName = await _getAndroidDeviceName();

      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;

        // Format: SwiftShare/1.0.0 (Android 13; Vivo V23) Flutter/3.8.1
        final userAgent =
            'SwiftShare/1.0.0 (Android ${androidInfo.version.release}; $deviceName) Flutter/3.8.1';

        _cachedUserAgent = userAgent;
        AppLogger.debug('Android User-Agent: $userAgent', 'DeviceInfo');
        return userAgent;
      } else {
        _cachedUserAgent = 'SwiftShare/1.0.0 Android App';
        return _cachedUserAgent!;
      }
    } catch (e) {
      AppLogger.error(
        'Failed to generate Android User-Agent',
        'DeviceInfo',
        e,
        StackTrace.current,
      );
      _cachedUserAgent = 'SwiftShare/1.0.0 Android App';
      return _cachedUserAgent!;
    }
  }

  /// Helper to capitalize first letter
  String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  // ----------------- AUTHENTICATION -----------------
  Future<Response> emailSignup(
    String fullName,
    String email,
    String password,
    String confirmPassword,
  ) async {
    final stopwatch = Stopwatch()..start();
    try {
      // Log API call with sanitized data
      final requestData = {
        'userName': fullName, // Map fullName to userName
        'email': email,
        'password': '[REDACTED]', // Never log actual password
      };
      AppLogger.api('POST', '/auth/register', 'API', requestData);

      final res = await dio.post(
        '/auth/register',
        data: {
          'userName': fullName, // Backend expects userName
          'email': email,
          'password': password,
        },
      );

      AppLogger.apiResponse(
        'POST',
        '/auth/register',
        res.statusCode ?? 0,
        'API',
        res.data,
      );
      AppLogger.performance('Email signup API call', stopwatch.elapsed, 'API');

      // Log success for user
      AppLogger.userAction(
        'User completed email signup',
        'API',
        true,
        UserMessageService.signupSuccess,
      );

      return res;
    } on DioException catch (e) {
      AppLogger.error(
        'Email signup API call failed',
        'API',
        e,
        StackTrace.current,
        true,
        UserMessageService.signupError,
      );
      throw Exception('Email signup failed: ${e.response?.data ?? e.message}');
    }
  }

  Future<Response> emailLogin(String email, String password) async {
    final stopwatch = Stopwatch()..start();
    try {
      // Log API call with sanitized data
      final requestData = {
        'email': email,
        'password': '[REDACTED]', // Never log actual password
      };
      AppLogger.api('POST', '/auth/login', 'API', requestData);

      final res = await dio.post(
        '/auth/login',
        data: {'email': email, 'password': password},
      );

      AppLogger.apiResponse(
        'POST',
        '/auth/login',
        res.statusCode ?? 0,
        'API',
        res.data,
      );
      AppLogger.performance('Email login API call', stopwatch.elapsed, 'API');

      // Log success for user
      AppLogger.userAction(
        'User completed email login',
        'API',
        true,
        UserMessageService.loginSuccess,
      );

      return res;
    } on DioException catch (e) {
      AppLogger.error(
        'Email login API call failed',
        'API',
        e,
        StackTrace.current,
        true,
        UserMessageService.loginError,
      );
      throw Exception('Email login failed: ${e.response?.data ?? e.message}');
    }
  }

  Future<Response> googleLogin(String idToken) async {
    final stopwatch = Stopwatch()..start();
    try {
      // Log API call with sanitized data
      final requestData = {
        'idToken': '[REDACTED]', // Never log actual ID token
      };
      AppLogger.api('POST', '/auth/google-login', 'API', requestData);

      final res = await dio.post(
        '/auth/google-login',
        data: {'idToken': idToken},
      );

      AppLogger.apiResponse(
        'POST',
        '/auth/google-login',
        res.statusCode ?? 0,
        'API',
        res.data,
      );
      AppLogger.performance('Google login API call', stopwatch.elapsed, 'API');

      // Log success for user
      AppLogger.userAction(
        'User completed Google login',
        'API',
        true,
        UserMessageService.googleSigninSuccess,
      );

      return res;
    } on DioException catch (e) {
      AppLogger.error(
        'Google login API call failed',
        'API',
        e,
        StackTrace.current,
        true,
        UserMessageService.googleSigninError,
      );
      throw Exception('Google login failed: ${e.response?.data ?? e.message}');
    }
  }

  Future<Response> googleSignup(String idToken) async {
    final stopwatch = Stopwatch()..start();
    try {
      // Log API call with sanitized data
      final requestData = {
        'idToken': '[REDACTED]', // Never log actual ID token
      };
      AppLogger.api('POST', '/auth/google-signup', 'API', requestData);

      final res = await dio.post(
        '/auth/google-signup',
        data: {'idToken': idToken},
      );

      AppLogger.apiResponse(
        'POST',
        '/auth/google-signup',
        res.statusCode ?? 0,
        'API',
        res.data,
      );
      AppLogger.performance('Google signup API call', stopwatch.elapsed, 'API');

      // Log success for user
      AppLogger.userAction(
        'User completed Google signup',
        'API',
        true,
        UserMessageService.googleSigninSuccess,
      );

      return res;
    } on DioException catch (e) {
      AppLogger.error(
        'Google signup API call failed',
        'API',
        e,
        StackTrace.current,
        true,
        UserMessageService.googleSigninError,
      );
      throw Exception('Google signup failed: ${e.response?.data ?? e.message}');
    }
  }

  Future<Response> logout() async {
    final stopwatch = Stopwatch()..start();
    try {
      AppLogger.api('POST', '/auth/logout', 'API');
      final res = await dio.post('/auth/logout');

      AppLogger.apiResponse(
        'POST',
        '/auth/logout',
        res.statusCode ?? 0,
        'API',
        res.data,
      );
      AppLogger.performance('Logout API call', stopwatch.elapsed, 'API');

      // Log security event
      AppLogger.security(
        'User initiated logout',
        'API',
        showToUser: true,
        userMessage: UserMessageService.logoutSuccess,
      );

      return res;
    } on DioException catch (e) {
      AppLogger.error(
        'Logout API call failed',
        'API',
        e,
        StackTrace.current,
        true,
        UserMessageService.logoutError,
      );
      throw Exception('Logout failed: ${e.response?.data ?? e.message}');
    }
  }

  // ----------------- EMAIL VERIFICATION -----------------
  Future<Response> sendVerificationCode(String email) async {
    final stopwatch = Stopwatch()..start();
    try {
      final requestData = {'email': email};
      AppLogger.api('POST', '/auth/send-verification-code', 'API', requestData);

      final res = await dio.post(
        '/auth/send-verification-code',
        data: {'email': email},
      );

      AppLogger.apiResponse(
        'POST',
        '/auth/send-verification-code',
        res.statusCode ?? 0,
        'API',
        res.data,
      );
      AppLogger.performance(
        'Send verification code API call',
        stopwatch.elapsed,
        'API',
      );

      // Log success for user
      AppLogger.userAction(
        'Verification code sent to user email',
        'API',
        true,
        UserMessageService.emailVerificationSent,
      );

      return res;
    } on DioException catch (e) {
      AppLogger.error(
        'Send verification code API call failed',
        'API',
        e,
        StackTrace.current,
        true,
        UserMessageService.emailVerificationError,
      );
      throw Exception(
        'Send verification code failed: ${e.response?.data ?? e.message}',
      );
    }
  }

  Future<Response> verifyCode(String email, String code) async {
    final stopwatch = Stopwatch()..start();
    try {
      // Construct token in format "email:code" as expected by backend
      final token = '$email:$code';
      
      final requestData = {
        'token': token, // Verification codes are not as sensitive as passwords/tokens
      };
      AppLogger.api('POST', '/auth/verify-email', 'API', requestData);

      final res = await dio.post(
        '/auth/verify-email',
        data: {'token': token},
      );

      AppLogger.apiResponse(
        'POST',
        '/auth/verify-email',
        res.statusCode ?? 0,
        'API',
        res.data,
      );
      AppLogger.performance('Verify code API call', stopwatch.elapsed, 'API');

      // Log success for user
      AppLogger.userAction(
        'User verified email successfully',
        'API',
        true,
        'Email verified successfully!',
      );

      return res;
    } on DioException catch (e) {
      AppLogger.error(
        'Verify code API call failed',
        'API',
        e,
        StackTrace.current,
        true,
        'Email verification failed. Please check the code and try again.',
      );
      throw Exception('Verify code failed: ${e.response?.data ?? e.message}');
    }
  }

  Future<Response> resendVerificationCode(String email) async {
    final stopwatch = Stopwatch()..start();
    try {
      final requestData = {'email': email};
      AppLogger.api(
        'POST',
        '/auth/resend-verification-code',
        'API',
        requestData,
      );

      final res = await dio.post(
        '/auth/resend-verification-code',
        data: {'email': email},
      );

      AppLogger.apiResponse(
        'POST',
        '/auth/resend-verification-code',
        res.statusCode ?? 0,
        'API',
        res.data,
      );
      AppLogger.performance(
        'Resend verification code API call',
        stopwatch.elapsed,
        'API',
      );

      // Log success for user
      AppLogger.userAction(
        'Verification code resent to user email',
        'API',
        true,
        'Verification code sent again. Please check your email.',
      );

      return res;
    } on DioException catch (e) {
      AppLogger.error(
        'Resend verification code API call failed',
        'API',
        e,
        StackTrace.current,
        true,
        'Failed to resend verification code. Please try again.',
      );
      throw Exception(
        'Resend verification code failed: ${e.response?.data ?? e.message}',
      );
    }
  }

  // ----------------- PASSWORD RESET -----------------
  Future<Response> sendPasswordResetCode(String email) async {
    final stopwatch = Stopwatch()..start();
    try {
      final requestData = {'email': email};
      AppLogger.api('POST', '/auth/forgot-password', 'API', requestData);

      final res = await dio.post(
        '/auth/forgot-password',
        data: {'email': email},
      );

      AppLogger.apiResponse(
        'POST',
        '/auth/forgot-password',
        res.statusCode ?? 0,
        'API',
        res.data,
      );
      AppLogger.performance(
        'Send password reset code API call',
        stopwatch.elapsed,
        'API',
      );

      // Log success for user
      AppLogger.userAction(
        'Password reset code sent to user email',
        'API',
        true,
        'Password reset code sent to your email.',
      );

      return res;
    } on DioException catch (e) {
      AppLogger.error(
        'Send password reset code API call failed',
        'API',
        e,
        StackTrace.current,
        true,
        'Failed to send password reset code. Please try again.',
      );
      throw Exception(
        'Send password reset code failed: ${e.response?.data ?? e.message}',
      );
    }
  }

  Future<Response> verifyPasswordResetCode(String email, String code) async {
    final stopwatch = Stopwatch()..start();
    try {
      final requestData = {
        'email': email,
        'code': code, // Reset codes are not as sensitive as passwords/tokens
      };
      AppLogger.api(
        'POST',
        '/auth/verify-password-reset-code',
        'API',
        requestData,
      );

      final res = await dio.post(
        '/auth/verify-password-reset-code',
        data: {'email': email, 'code': code},
      );

      AppLogger.apiResponse(
        'POST',
        '/auth/verify-password-reset-code',
        res.statusCode ?? 0,
        'API',
        res.data,
      );
      AppLogger.performance(
        'Verify password reset code API call',
        stopwatch.elapsed,
        'API',
      );

      // Log success for user
      AppLogger.userAction(
        'Password reset code verified successfully',
        'API',
        true,
        'Reset code verified. You can now set a new password.',
      );

      return res;
    } on DioException catch (e) {
      AppLogger.error(
        'Verify password reset code API call failed',
        'API',
        e,
        StackTrace.current,
        true,
        'Invalid reset code. Please check and try again.',
      );
      throw Exception(
        'Verify password reset code failed: ${e.response?.data ?? e.message}',
      );
    }
  }

  Future<Response> resetPassword(
    String email,
    String code,
    String newPassword,
  ) async {
    final stopwatch = Stopwatch()..start();
    try {
      // Sanitize sensitive data for logging
      final requestData = {
        'token': '[REDACTED]', // Never log tokens
        'newPassword': '[REDACTED]', // Never log actual passwords
      };
      AppLogger.api('POST', '/auth/reset-password', 'API', requestData);

      final res = await dio.post(
        '/auth/reset-password',
        data: {
          'token': '$email:$code', // Backend expects "email:code" format
          'newPassword': newPassword,
        },
      );

      AppLogger.apiResponse(
        'POST',
        '/auth/reset-password',
        res.statusCode ?? 0,
        'API',
        res.data,
      );
      AppLogger.performance(
        'Reset password API call',
        stopwatch.elapsed,
        'API',
      );

      // Log success for user
      AppLogger.security(
        'User password reset successfully',
        'API',
        showToUser: true,
        userMessage:
            'Password reset successfully! You can now login with your new password.',
      );

      return res;
    } on DioException catch (e) {
      AppLogger.error(
        'Reset password API call failed',
        'API',
        e,
        StackTrace.current,
        true,
        'Failed to reset password. Please try again.',
      );
      throw Exception(
        'Reset password failed: ${e.response?.data ?? e.message}',
      );
    }
  }

  Future<Response> resendPasswordResetCode(String email) async {
    final stopwatch = Stopwatch()..start();
    try {
      final requestData = {'email': email};
      AppLogger.api(
        'POST',
        '/auth/resend-password-reset-code',
        'API',
        requestData,
      );

      final res = await dio.post(
        '/auth/resend-password-reset-code',
        data: {'email': email},
      );

      AppLogger.apiResponse(
        'POST',
        '/auth/resend-password-reset-code',
        res.statusCode ?? 0,
        'API',
        res.data,
      );
      AppLogger.performance(
        'Resend password reset code API call',
        stopwatch.elapsed,
        'API',
      );

      // Log success for user
      AppLogger.userAction(
        'Password reset code resent to user email',
        'API',
        true,
        'Password reset code sent again. Please check your email.',
      );

      return res;
    } on DioException catch (e) {
      AppLogger.error(
        'Resend password reset code API call failed',
        'API',
        e,
        StackTrace.current,
        true,
        'Failed to resend password reset code. Please try again.',
      );
      throw Exception(
        'Resend password reset code failed: ${e.response?.data ?? e.message}',
      );
    }
  }

  Future<Response> getUserProfile() async {
    final stopwatch = Stopwatch()..start();
    try {
      AppLogger.api('GET', '/auth/profile', 'API');
      final res = await dio.get('/auth/profile');
      AppLogger.apiResponse('GET', '/auth/profile', res.statusCode ?? 0, 'API');
      AppLogger.performance(
        'Get user profile API call',
        stopwatch.elapsed,
        'API',
      );
      return res;
    } on DioException catch (e) {
      AppLogger.error('Get user profile failed', 'API', e, StackTrace.current);
      throw Exception(
        'Get user profile failed: ${e.response?.data ?? e.message}',
      );
    }
  }

  // ----------------- UTILITIES -----------------

  /// Get current device information for debugging (cached)
  Future<Map<String, dynamic>> getDeviceInfo() async {
    // Return cached device info if available
    if (_cachedDeviceInfo != null) {
      return _cachedDeviceInfo!;
    }

    try {
      final deviceName = await _getAndroidDeviceName();
      final userAgent = await _getAndroidUserAgent();

      // Get detailed Android info
      Map<String, dynamic> detailedInfo = {};
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        detailedInfo = {
          'manufacturer': androidInfo.manufacturer,
          'model': androidInfo.model,
          'brand': androidInfo.brand,
          'device': androidInfo.device,
          'product': androidInfo.product,
          'androidVersion': androidInfo.version.release,
          'apiLevel': androidInfo.version.sdkInt,
          'fingerprint': androidInfo.fingerprint,
        };
      }

      // Cache the device info
      _cachedDeviceInfo = {
        'deviceName': deviceName,
        'userAgent': userAgent,
        'platform': Platform.operatingSystem,
        'detailedInfo': detailedInfo,
      };

      return _cachedDeviceInfo!;
    } catch (e) {
      AppLogger.error('Failed to get device info: $e', 'API', e);
      final errorInfo = {
        'deviceName': 'Android Device',
        'userAgent': 'SwiftShare Android App',
        'error': e.toString(),
      };
      // Don't cache error responses
      return errorInfo;
    }
  }

  Future<bool> isAuthenticated() async {
    try {
      // Use token lifecycle service for more comprehensive session validation
      if (_tokenLifecycleService != null) {
        return await _tokenLifecycleService!.isSessionValid();
      }

      // Fallback to basic token check
      final accessToken = await _tokens.getAccessToken();
      if (accessToken == null) return false;
      return !_isTokenExpired(accessToken);
    } catch (_) {
      return false;
    }
  }

  Future<bool> _refreshToken() async {
    try {
      final refresh = await _tokens.getRefreshToken();
      if (refresh == null) return false;

      final res = await dio.post(
        '/auth/refresh-token',
        data: {'refreshToken': refresh},
      );

      if (res.statusCode == 200 && res.data['success'] == true) {
        final newAccess = res.data['accessToken'] as String?;
        final newRefresh = res.data['refreshToken'] as String?;
        if (newAccess != null) {
          await _tokens.saveTokens(newAccess, newRefresh ?? refresh);
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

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
    } catch (_) {
      return true;
    }
  }

  /// Get time until current token expires
  Future<Duration?> getTimeUntilTokenExpiry() async {
    return await _tokenLifecycleService?.getTimeUntilTokenExpiry();
  }

  /// Manually refresh tokens
  Future<bool> refreshTokensManually() async {
    if (_tokenLifecycleService != null) {
      return await _tokenLifecycleService!.refreshTokensManually();
    }
    return await _refreshToken();
  }

  /// Update user activity (call this on user interactions)
  void updateUserActivity() {
    _tokenLifecycleService?.updateActivity();
  }

  /// Check if session is valid (includes inactivity timeout)
  Future<bool> isSessionValid() async {
    if (_tokenLifecycleService != null) {
      return await _tokenLifecycleService!.isSessionValid();
    }
    return await isAuthenticated();
  }

  /// Dispose of the API client and cleanup resources
  void dispose() {
    _tokenLifecycleService?.dispose();
    AppLogger.debug('API client disposed', 'API');
  }
}
