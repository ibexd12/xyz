// services/auth_service.dart
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../core/auth/token_storage.dart';

class AuthService extends ChangeNotifier {
  bool _isLoggedIn = false;
  String _userName = '';
  String _userEmail = '';
  int _userRole = 1; // 1 = user, 2 = admin
  bool _isNewUser = false; // Track if user is new
  String _profileImageUrl = '';

  // Use TokenStorage instead of FlutterSecureStorage directly
  final _tokenStorage = TokenStorage();

  bool get isLoggedIn => _isLoggedIn;
  String get userName => _userName;
  String get userEmail => _userEmail;
  bool get isNewUser => _isNewUser; // Getter for new user status
  String get profileImageUrl => _profileImageUrl;
  int get userRole => _userRole;

  AuthService() {
    _loadAuthState();
  }

  Future<void> _loadAuthState() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    _isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    _userName = prefs.getString('userName') ?? '';
    _userEmail = prefs.getString('userEmail') ?? '';
    _userRole = prefs.getInt('userRole') ?? 1; // Default to user role
    _isNewUser =
        prefs.getBool('isNewUser') ?? true; // Default to true for new users
    _profileImageUrl = prefs.getString('profileImageUrl') ?? '';

    // Debug print removed

    notifyListeners();
  }

  // Method to manually reload auth state
  Future<void> reloadAuthState() async {
    await _loadAuthState();
  }

  Future<bool> login(String email, String password) async {
    // Simulate API call
    await Future.delayed(Duration(seconds: 2));

    if (email.isNotEmpty && password.isNotEmpty) {
      _isLoggedIn = true;
      _userEmail = email;

      // Use email prefix as default name
      _userName = email.split('@')[0];

      // Mark as not new user after first login
      _isNewUser = false;

      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);
      await prefs.setString('userName', _userName);
      await prefs.setString('userEmail', _userEmail);
      await prefs.setInt('userRole', _userRole);
      await prefs.setBool('isNewUser', false);

      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> signup(String fullName, String email, String password) async {
    // Simulate API call
    await Future.delayed(Duration(seconds: 2));

    if (fullName.isNotEmpty && email.isNotEmpty && password.isNotEmpty) {
      _isLoggedIn = true;
      _userName = fullName;
      _userEmail = email;
      _isNewUser = true; // New user signing up

      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);
      await prefs.setString('userName', _userName);
      await prefs.setString('userEmail', _userEmail);
      await prefs.setInt('userRole', _userRole);
      await prefs.setBool('isNewUser', true); // Mark as new user

      notifyListeners();
      return true;
    }
    return false;
  }

  // Add method to update user data
  Future<void> updateUserData(
    String fullName,
    String email, {
    int userRole = 1,
    String? userId,
    String? profileImageUrl,
  }) async {
    // Debug print removed
    // Debug print removed
    // Debug print removed
    // Debug print removed

    // Save to preferences first
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.setString('userName', fullName);
    await prefs.setString('userEmail', email);
    await prefs.setInt('userRole', userRole);
    if (userId != null) {
      await prefs.setString('userId', userId);
    }
    if (profileImageUrl != null && profileImageUrl.isNotEmpty) {
      await prefs.setString('profileImageUrl', profileImageUrl);
      _profileImageUrl = profileImageUrl;
    }

    // Then update the internal state
    _isLoggedIn = true;
    _userName = fullName;
    _userEmail = email;
    _userRole = userRole;

    // Debug print removed
    // Debug print removed
    if (userId != null) {
      // Debug print removed
    }
    // Debug print removed

    notifyListeners();
  }

  // Add method to update profile picture
  void updateProfilePicture(String imageUrl) {
    _profileImageUrl = imageUrl;

    SharedPreferences.getInstance().then((prefs) {
      prefs.setString('profileImageUrl', imageUrl);
    });

    notifyListeners();
  }

  Future<void> logout() async {
    _isLoggedIn = false;
    _userName = '';
    _userEmail = '';
    _userRole = 1;
    _isNewUser = false;
    _profileImageUrl = '';

    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    notifyListeners();
  }

  Future<bool> resetPassword(String email) async {
    // Simulate API call
    await Future.delayed(Duration(seconds: 2));
    return email.isNotEmpty;
  }

  void signOut() {
    _userName = '';
    _userEmail = '';
    _userRole = 1;
    _isNewUser = false;
    _profileImageUrl = '';
    notifyListeners();
  }

  // ==================== TOKEN MANAGEMENT ====================

  /// Save both access and refresh tokens (delegates to TokenStorage)
  Future<void> saveTokens(String accessToken, String refreshToken) async {
    await _tokenStorage.saveTokens(accessToken, refreshToken);
  }

  /// Save access token securely
  Future<void> saveAccessToken(String token) async {
    // For compatibility, but prefer using saveTokens()
    final refreshToken = await _tokenStorage.getRefreshToken() ?? '';
    await _tokenStorage.saveTokens(token, refreshToken);
  }

  /// Save refresh token securely
  Future<void> saveRefreshToken(String token) async {
    // For compatibility, but prefer using saveTokens()
    final accessToken = await _tokenStorage.getAccessToken() ?? '';
    await _tokenStorage.saveTokens(accessToken, token);
  }

  /// Get access token
  Future<String?> getAccessToken() async {
    return await _tokenStorage.getAccessToken();
  }

  /// Get refresh token
  Future<String?> getRefreshToken() async {
    return await _tokenStorage.getRefreshToken();
  }

  /// Clear all tokens
  Future<void> clearTokens() async {
    await _tokenStorage.clearTokens();
  }

  /// Check if user has valid access token
  Future<bool> hasValidToken() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }
}
