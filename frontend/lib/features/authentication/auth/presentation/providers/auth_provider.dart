import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as provider_package;
import '../../../../../core/auth/api_client.dart';
import '../../../../../core/auth/logger.dart';
import '../../../../../core/auth/env.dart';
import '../../../../../core/auth/token_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../../services/auth_service.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());
final apiClientProvider = Provider<ApiClient>(
  (ref) {
    final apiClient = ApiClient(ref.read(tokenStorageProvider));
    // The ApiClient will automatically initialize the TokenLifecycleService
    return apiClient;
  },
);

final authProvider = StateNotifierProvider<AuthNotifier, bool>((ref) {
  final api = ref.read(apiClientProvider);
  final authNotifier = AuthNotifier(api, ref.read(tokenStorageProvider));
  
  // Set up session expiry callback
  authNotifier._setupSessionExpiredCallback();
  
  return authNotifier;
});

class AuthNotifier extends StateNotifier<bool> {
  final ApiClient api;
  final TokenStorage storage;

  AuthNotifier(this.api, this.storage) : super(false);
  
  /// Setup callback for session expiry handling
  void _setupSessionExpiredCallback() {
    // Note: The TokenLifecycleService in ApiClient will handle session expiry
    // and call the onSessionExpired callback which logs the user out
  }

  bool _isInvalidCredentialError(Object error) {
    final raw = error.toString().toLowerCase();
    return raw.contains('invalid email or password') ||
        raw.contains('unauthorized') ||
        raw.contains('401');
  }
  
  /// Handle automatic session expiry (called by TokenLifecycleService)
  Future<void> handleSessionExpiry() async {
    try {
      AppLogger.security(
        'AuthProvider: Handling automatic session expiry',
        'Auth',
        showToUser: true,
        userMessage: 'Your session has expired due to inactivity. Please log in again.',
      );
      
      // Clear tokens and update state
      await storage.clear();
      state = false;
      
      AppLogger.success(
        'AuthProvider: Session expiry handled successfully',
        'Auth',
      );
    } catch (e) {
      AppLogger.error(
        'AuthProvider: Error handling session expiry',
        'Auth',
        e,
        StackTrace.current,
      );
      // Still clear tokens and update state
      await storage.clear();
      state = false;
    }
  }

  Future<void> register(
    String fullName,
    String email,
    String password,
    String confirmPassword,
    BuildContext context,
  ) async {
    try {
      AppLogger.debug('AuthProvider: Starting registration...', 'Auth');
      final res = await api.emailSignup(
        fullName,
        email,
        password,
        confirmPassword,
      );
      if (res.data['success'] == true) {
        AppLogger.debug(
          'AuthProvider: Registration successful, saving tokens...',
          'Auth',
        );
        await storage.saveTokens(
          res.data['accessToken'],
          res.data['refreshToken'],
        );
        
        // Update AuthService with user data
        final userName = res.data['data']?['userName'] ?? fullName;
        final userRole = res.data['data']?['role'] ?? 'User';
        final userId = res.data['data']?['userId'];
        
        AppLogger.debug('AuthProvider: Role from API: $userRole', 'Auth');
        AppLogger.debug('AuthProvider: UserId from API: $userId', 'Auth');
        final numericRole = userRole is String ? (userRole == 'Admin' ? 2 : 1) : userRole;
        AppLogger.debug('AuthProvider: Converted role to: $numericRole', 'Auth');
            
        final authService = provider_package.Provider.of<AuthService>(
          context,
          listen: false,
        );
        await authService.updateUserData(userName, email, userRole: numericRole, userId: userId, profileImageUrl: res.data['data']?['avatarUrl']);
        
        state = true;
        AppLogger.success(
          'AuthProvider: Registration completed successfully',
          'Auth',
        );
      } else {
        AppLogger.error(
          'AuthProvider: Registration failed: ${res.data['message']}',
          'Auth',
        );
        throw Exception(res.data['message']);
      }
    } catch (e) {
      AppLogger.error('AuthProvider: Registration error: $e', 'Auth', e);
      rethrow;
    }
  }

  Future<int> login(String email, String password, BuildContext context) async {
    try {
      AppLogger.debug('AuthProvider: Starting login...', 'Auth');
      final res = await api.emailLogin(email, password);
      if (res.data['success'] == true) {
        AppLogger.debug(
          'AuthProvider: Login successful, saving tokens...',
          'Auth',
        );
        await storage.saveTokens(
          res.data['data']['token'],
          res.data['data']['refreshToken'],
        );
        
        // Update AuthService with user data
        final fullName =
            res.data['data']['userName'] ??
            res.data['data']['name'] ??
            email.split('@')[0];
        final userRole = res.data['data']['role'] ?? 'User';
        final userId = res.data['data']['userId'];
        
        AppLogger.debug('AuthProvider: Role from API: $userRole', 'Auth');
        AppLogger.debug('AuthProvider: UserId from API: $userId', 'Auth');
        final numericRole = userRole is String ? (userRole == 'Admin' ? 2 : 1) : userRole;
        AppLogger.debug('AuthProvider: Converted role to: $numericRole', 'Auth');
            
        final authService = provider_package.Provider.of<AuthService>(
          context,
          listen: false,
        );
        await authService.updateUserData(fullName, email, userRole: numericRole, userId: userId, profileImageUrl: res.data['data']?['avatarUrl']);
        
        state = true;
        AppLogger.success('AuthProvider: Login completed successfully', 'Auth');
        return numericRole; // Return the role
      } else {
        AppLogger.error(
          'AuthProvider: Login failed: ${res.data['message']}',
          'Auth',
        );
        throw Exception(res.data['message']);
      }
    } catch (e) {
      AppLogger.error('AuthProvider: Login error: $e', 'Auth', e);
      if (_isInvalidCredentialError(e)) {
        throw Exception('Email or password is wrong');
      }
      rethrow;
    }
  }

  Future<void> googleLogin(BuildContext context) async {
    try {
      AppLogger.debug('AuthProvider: Starting Google login...', 'Auth');
      final googleSignIn = GoogleSignIn(serverClientId: Env.googleWebClientId);
      final account = await googleSignIn.signIn();
      final auth = await account?.authentication;

      if (auth == null || auth.idToken == null) {
        AppLogger.error(
          'AuthProvider: Google sign-in failed - no auth or idToken',
          'Auth',
        );
        throw Exception('Google sign-in failed');
      }

      AppLogger.debug(
        'AuthProvider: Google sign-in successful, calling API...',
        'Auth',
      );
      final res = await api.googleLogin(auth.idToken!);
      if (res.data['success'] == true) {
        AppLogger.debug(
          'AuthProvider: Google login API successful, saving tokens...',
          'Auth',
        );
        await storage.saveTokens(
          res.data['data']?['token'],
          res.data['data']?['refreshToken'],
        );
        
        // Update AuthService with user data
        final fullName =
            res.data['data']?['userName'] ??
            res.data['data']?['name'] ??
            account?.displayName ??
            account?.email.split('@')[0] ??
            'User';
        final userRoleRaw = res.data['data']?['role'];
        final userRole = userRoleRaw is String ? (userRoleRaw == 'Admin' ? 2 : 1) : (userRoleRaw ?? 1);
        final userId = res.data['data']?['userId'];
            
        final authService = provider_package.Provider.of<AuthService>(
          context,
          listen: false,
        );
        await authService.updateUserData(fullName, account?.email ?? '', userRole: userRole, userId: userId, profileImageUrl: res.data['data']?['avatarUrl'] ?? account?.photoUrl);
        
        state = true;
        AppLogger.success(
          'AuthProvider: Google login completed successfully',
          'Auth',
        );
      } else {
        AppLogger.error(
          'AuthProvider: Google login API failed: ${res.data['message']}',
          'Auth',
        );
        throw Exception(res.data['message']);
      }
    } catch (e) {
      AppLogger.error('AuthProvider: Google login error: $e', 'Auth', e);
      rethrow;
    }
  }

  // ✅ ADDED: Google Signup method
  Future<void> googleSignup(BuildContext context) async {
    try {
      AppLogger.debug('AuthProvider: Starting Google signup...', 'Auth');
      final googleSignIn = GoogleSignIn(serverClientId: Env.googleWebClientId);
      final account = await googleSignIn.signIn();
      final auth = await account?.authentication;

      if (auth == null || auth.idToken == null) {
        AppLogger.error(
          'AuthProvider: Google signup failed - no auth or idToken',
          'Auth',
        );
        throw Exception('Google sign-in failed');
      }

      AppLogger.debug(
        'AuthProvider: Google sign-in successful, calling API...',
        'Auth',
      );
      final res = await api.googleSignup(auth.idToken!);
      if (res.data['success'] == true) {
        AppLogger.debug(
          'AuthProvider: Google signup API successful, saving tokens...',
          'Auth',
        );
        await storage.saveTokens(
          res.data['data']?['token'],
          res.data['data']?['refreshToken'],
        );
        
        // Update AuthService with user data
        final fullName =
            res.data['data']?['userName'] ??
            res.data['data']?['name'] ??
            account?.displayName ??
            account?.email.split('@')[0] ??
            'User';
        final userRoleRaw = res.data['data']?['role'];
        final userRole = userRoleRaw is String ? (userRoleRaw == 'Admin' ? 2 : 1) : (userRoleRaw ?? 1);
        final userId = res.data['data']?['userId'];
            
        final authService = provider_package.Provider.of<AuthService>(
          context,
          listen: false,
        );
        await authService.updateUserData(fullName, account?.email ?? '', userRole: userRole, userId: userId, profileImageUrl: res.data['data']?['avatarUrl'] ?? account?.photoUrl);
        
        state = true;
        AppLogger.success(
          'AuthProvider: Google signup completed successfully',
          'Auth',
        );
      } else {
        AppLogger.error(
          'AuthProvider: Google signup API failed: ${res.data['message']}',
          'Auth',
        );
        throw Exception(res.data['message']);
      }
    } catch (e) {
      AppLogger.error('AuthProvider: Google signup error: $e', 'Auth', e);
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      AppLogger.debug('AuthProvider: Starting logout...', 'Auth');
      await api.logout();
      AppLogger.debug(
        'AuthProvider: API logout successful, clearing tokens...',
        'Auth',
      );
      await storage.clear();
      
      // Dispose API client resources
      api.dispose();
      
      state = false;
      AppLogger.success('AuthProvider: Logout completed successfully', 'Auth');
    } catch (e) {
      AppLogger.error('AuthProvider: Logout error: $e', 'Auth', e);
      // Still clear tokens even if API call fails
      await storage.clear();
      api.dispose();
      state = false;
      rethrow;
    }
  }
  
  /// Check if current session is valid (includes inactivity timeout)
  Future<bool> isSessionValid() async {
    try {
      return await api.isSessionValid();
    } catch (e) {
      AppLogger.error(
        'AuthProvider: Error checking session validity',
        'Auth',
        e,
        StackTrace.current,
      );
      return false;
    }
  }
  
  /// Get time until current token expires
  Future<Duration?> getTimeUntilTokenExpiry() async {
    try {
      return await api.getTimeUntilTokenExpiry();
    } catch (e) {
      AppLogger.error(
        'AuthProvider: Error getting token expiry time',
        'Auth',
        e,
        StackTrace.current,
      );
      return null;
    }
  }
  
  /// Manually refresh tokens
  Future<bool> refreshTokens() async {
    try {
      AppLogger.debug('AuthProvider: Manual token refresh requested', 'Auth');
      final refreshed = await api.refreshTokensManually();
      
      if (refreshed) {
        AppLogger.success('AuthProvider: Manual token refresh successful', 'Auth');
      } else {
        AppLogger.error(
          'AuthProvider: Manual token refresh failed',
          'Auth',
          null,
          StackTrace.current,
          true,
          'Failed to refresh session. Please log in again.',
        );
      }
      
      return refreshed;
    } catch (e) {
      AppLogger.error(
        'AuthProvider: Manual token refresh error',
        'Auth',
        e,
        StackTrace.current,
        true,
        'Failed to refresh session. Please log in again.',
      );
      return false;
    }
  }
  
  /// Update user activity (call this on user interactions)
  void updateUserActivity() {
    api.updateUserActivity();
  }
}

// Loading state notifier
class AuthLoadingNotifier extends StateNotifier<bool> {
  AuthLoadingNotifier() : super(false);

  void setLoading(bool loading) {
    state = loading;
  }
}

// Add loading state provider
final authLoadingProvider = StateNotifierProvider<AuthLoadingNotifier, bool>((
  ref,
) {
  return AuthLoadingNotifier();
});
