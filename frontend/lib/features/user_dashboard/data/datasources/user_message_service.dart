import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// Service for displaying user-friendly messages without exposing sensitive information
class UserMessageService {
  static final UserMessageService _instance = UserMessageService._internal();
  factory UserMessageService() => _instance;
  UserMessageService._internal();

  // Global key for accessing scaffold messenger
  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  /// Show success message to user
  static void showSuccess(String message) {
    _showSnackBar(
      message,
      backgroundColor: AppTheme.successColor,
      icon: Icons.check_circle,
    );
  }

  /// Show error message to user
  static void showError(String message) {
    _showSnackBar(message, backgroundColor: AppTheme.errorColor, icon: Icons.error);
  }

  /// Show warning message to user
  static void showWarning(String message) {
    _showSnackBar(message, backgroundColor: AppTheme.warningColor, icon: Icons.warning);
  }

  /// Show info message to user
  static void showInfo(String message) {
    _showSnackBar(message, backgroundColor: AppTheme.infoColor, icon: Icons.info);
  }

  /// Show loading message to user
  static void showLoading(String message) {
    _showSnackBar(
      message,
      backgroundColor: AppTheme.lightTextPrimary,
      icon: Icons.hourglass_empty,
      duration: const Duration(seconds: 2),
    );
  }

  static void _showSnackBar(
    String message, {
    required Color backgroundColor,
    required IconData icon,
    Duration duration = const Duration(seconds: 3),
  }) {
    final scaffoldMessenger = scaffoldMessengerKey.currentState;
    if (scaffoldMessenger != null) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          backgroundColor: backgroundColor,
          duration: duration,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  // Predefined user-friendly messages for common operations
  static const String loginSuccess =
      'Welcome back! You have been logged in successfully.';
  static const String loginError =
      'Login failed. Please check your credentials and try again.';
  static const String signupSuccess =
      'Account created successfully! Please verify your email.';
  static const String signupError =
      'Account creation failed. Please try again.';
  static const String tokenRefreshError =
      'Session expired. Please log in again.';
  static const String networkError =
      'Network error. Please check your connection and try again.';
  static const String logoutSuccess = 'You have been logged out successfully.';
  static const String logoutError = 'Logout failed. Please try again.';
  static const String tokenSaveSuccess =
      'Authentication completed successfully.';
  static const String tokenSaveError =
      'Authentication failed. Please try again.';
  static const String googleSigninSuccess =
      'Google sign-in completed successfully.';
  static const String googleSigninError =
      'Google sign-in failed. Please try again.';
  static const String emailVerificationSent =
      'Verification email sent. Please check your inbox.';
  static const String emailVerificationError =
      'Failed to send verification email. Please try again.';
}
