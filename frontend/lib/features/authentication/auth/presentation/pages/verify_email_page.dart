import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:provider/provider.dart'
    as provider_package;
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/widgets.dart';
import '../../../../../core/auth/logger.dart';
import '../../../../../services/auth_service.dart';
import '../providers/auth_provider.dart';

class VerifyEmailPage extends ConsumerStatefulWidget {
  final String?
  email; // Make email optional to support different argument types
  const VerifyEmailPage({super.key, this.email});

  @override
  ConsumerState<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends ConsumerState<VerifyEmailPage> {
  final _codeController = TextEditingController();
  bool _loading = false;
  String? _msg;

  // Signup data (populated if this is signup verification)
  String? userEmail;
  String? fullName;
  String? password;
  String? confirmPassword;
  bool isSignup = false;

  @override
  void initState() {
    super.initState();
    AppLogger.debug('VerifyEmailPage - initState START', 'VerifyEmailPage');
    // Ensure userEmail is set from widget parameter if available
    if (widget.email != null) {
      userEmail = widget.email;
      AppLogger.debug(
        'VerifyEmailPage - initState set userEmail from widget: $userEmail',
        'VerifyEmailPage',
      );
    }
    AppLogger.debug('VerifyEmailPage - initState END', 'VerifyEmailPage');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppLogger.debug(
      'VerifyEmailPage - didChangeDependencies called',
      'VerifyEmailPage',
    );
    AppLogger.debug(
      'VerifyEmailPage - widget.email: ${widget.email}',
      'VerifyEmailPage',
    );
    _initializeFromArguments();
  }

  void _initializeFromArguments() {
    AppLogger.debug(
      'VerifyEmailPage - _initializeFromArguments START',
      'VerifyEmailPage',
    );

    // Handle different argument types
    // FIXED: Handle both ModalRoute arguments and GoRouter extra data
    final modalArgs = ModalRoute.of(context)?.settings.arguments;
    final goRouterArgs = GoRouterState.of(context).extra;

    // Also check for widget parameters (from router builder)
    final widgetEmail = widget.email;

    // Debug logging to see what data we're receiving
    AppLogger.debug(
      'VerifyEmailPage - modalArgs: $modalArgs',
      'VerifyEmailPage',
    );
    AppLogger.debug(
      'VerifyEmailPage - goRouterArgs: $goRouterArgs',
      'VerifyEmailPage',
    );
    AppLogger.debug(
      'VerifyEmailPage - widgetEmail: $widgetEmail',
      'VerifyEmailPage',
    );
    AppLogger.debug(
      'VerifyEmailPage - widget.email: ${widget.email}',
      'VerifyEmailPage',
    );

    // Check for Map data first (from signup flow)
    if (modalArgs is Map<String, dynamic> && modalArgs.isNotEmpty) {
      // New signup flow with all user data from ModalRoute
      userEmail = modalArgs['email'] as String?;
      fullName = modalArgs['fullName'] as String?;
      password = modalArgs['password'] as String?;
      confirmPassword = modalArgs['confirmPassword'] as String?;
      isSignup = modalArgs['isSignup'] as bool? ?? false;
      AppLogger.debug(
        'VerifyEmailPage - Using modalArgs, email: $userEmail',
        'VerifyEmailPage',
      );
    } else if (goRouterArgs is Map<String, dynamic> &&
        goRouterArgs.isNotEmpty) {
      // New signup flow with all user data from GoRouter
      userEmail = goRouterArgs['email'] as String?;
      fullName = goRouterArgs['fullName'] as String?;
      password = goRouterArgs['password'] as String?;
      confirmPassword = goRouterArgs['confirmPassword'] as String?;
      isSignup = goRouterArgs['isSignup'] as bool? ?? false;
      AppLogger.debug(
        'VerifyEmailPage - Using goRouterArgs, email: $userEmail',
        'VerifyEmailPage',
      );
    } else if (modalArgs is String) {
      // Legacy: just email string from ModalRoute
      userEmail = modalArgs;
      isSignup = false;
      AppLogger.debug(
        'VerifyEmailPage - Using modalArgs string, email: $userEmail',
        'VerifyEmailPage',
      );
    } else if (widgetEmail != null) {
      // Email from widget parameter (from router builder)
      AppLogger.debug(
        'VerifyEmailPage - widgetEmail is not null: $widgetEmail',
        'VerifyEmailPage',
      );
      userEmail = widgetEmail;
      isSignup = false;
      AppLogger.debug(
        'VerifyEmailPage - Using widgetEmail, email: $userEmail',
        'VerifyEmailPage',
      );
    } else if (widget.email != null) {
      // Direct email parameter - fallback check
      AppLogger.debug(
        'VerifyEmailPage - widget.email is not null: ${widget.email}',
        'VerifyEmailPage',
      );
      userEmail = widget.email;
      isSignup = false;
      AppLogger.debug(
        'VerifyEmailPage - Using widget.email, email: $userEmail',
        'VerifyEmailPage',
      );
    } else {
      // Final fallback - try to get email from any available source
      final fallbackEmail = widget.email ?? widgetEmail;
      if (fallbackEmail != null) {
        userEmail = fallbackEmail.toString();
        isSignup = false;
        AppLogger.debug(
          'VerifyEmailPage - Using fallback, email: $userEmail',
          'VerifyEmailPage',
        );
      } else {
        AppLogger.debug(
          'VerifyEmailPage - No email found in any source',
          'VerifyEmailPage',
        );
      }
    }

    AppLogger.debug(
      'VerifyEmailPage - Final userEmail: $userEmail',
      'VerifyEmailPage',
    );
    AppLogger.debug(
      'VerifyEmailPage - _initializeFromArguments END',
      'VerifyEmailPage',
    );
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() => _msg = "Please enter the verification code");
      return;
    }

    if (code.length != 6 || !RegExp(r'^\d+$').hasMatch(code)) {
      setState(() => _msg = "Please enter a valid 6-digit code");
      return;
    }

    // Debug logging to see what's happening
    AppLogger.debug(
      'VerifyEmailPage - _verify called, userEmail: $userEmail',
      'VerifyEmailPage',
    );
    AppLogger.debug(
      'VerifyEmailPage - widget.email: ${widget.email}',
      'VerifyEmailPage',
    );

    if (userEmail == null) {
      setState(() => _msg = "Email not found. Please go back and try again.");
      return;
    }

    setState(() {
      _loading = true;
      _msg = null;
    });

    try {
      final api = ref.read(apiClientProvider);

      AppLogger.info(
        'Starting verification for email: $userEmail, code: $code',
        'VerifyEmailPage',
      );
      AppLogger.info(
        'isSignup: $isSignup, fullName: $fullName',
        'VerifyEmailPage',
      );

      // Step 1: Verify the code
      final verifyRes = await api.verifyCode(userEmail!, code);

      AppLogger.info(
        'Verify response: ${verifyRes.statusCode}, data: ${verifyRes.data}',
        'VerifyEmailPage',
      );

      if (verifyRes.statusCode == 200 && verifyRes.data['success'] == true) {
        if (isSignup &&
            fullName != null &&
            password != null &&
            confirmPassword != null) {
          // Step 2: If this is signup flow, now register the user
          AppLogger.info(
            'Email verified, proceeding with signup',
            'VerifyEmailPage',
          );

          final signupRes = await api.emailSignup(
            fullName!,
            userEmail!,
            password!,
            confirmPassword!,
          );

          AppLogger.info(
            'Signup response: ${signupRes.statusCode}, data: ${signupRes.data}',
            'VerifyEmailPage',
          );

          if (signupRes.statusCode == 200 &&
              signupRes.data['success'] == true) {
            // Save tokens if provided
            final storage = ref.read(tokenStorageProvider);
            final authData = signupRes.data['data'];
            
            if (authData != null && 
                authData['token'] != null &&
                authData['refreshToken'] != null) {
              await storage.saveTokens(
                authData['token'],
                authData['refreshToken'],
              );
              AppLogger.success('Tokens saved successfully', 'VerifyEmailPage');
            } else {
              AppLogger.error('Tokens missing in signup response', 'VerifyEmailPage');
            }

            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  "Account created successfully! Welcome to SwiftShare!",
                ),
                backgroundColor: AppTheme.successColor,
              ),
            );

            // Update AuthService with user data
            if (fullName != null && userEmail != null) {
              final authService = provider_package.Provider.of<AuthService>(
                context,
                listen: false,
              );
              authService.updateUserData(fullName!, userEmail!);
            }

            // Check if user role is provided in the response
            final userRole = authData?['role'];
            final isAdmin = userRole.toString().toLowerCase() == 'admin' || userRole == 2;

            // Navigate based on user role
            if (isAdmin) {
              // Admin role
              context.go('/dashboard');
            } else {
              // Regular user role (default)
              context.go('/user-dashboard');
            }
          } else {
            AppLogger.error(
              'Signup failed: ${signupRes.data}',
              'VerifyEmailPage',
            );
            setState(
              () => _msg =
                  signupRes.data['message'] ??
                  'Signup failed after verification',
            );
          }
        } else {
          // Regular email verification (not signup)
          AppLogger.info(
            'Regular email verification completed',
            'VerifyEmailPage',
          );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Email verified successfully! You can now sign in.",
              ),
              backgroundColor: AppTheme.successColor,
            ),
          );
          context.go('/login');
        }
      } else {
        AppLogger.error(
          'Verification failed: ${verifyRes.data}',
          'VerifyEmailPage',
        );
        setState(
          () => _msg = verifyRes.data['message'] ?? 'Verification failed',
        );
      }
    } catch (e) {
      AppLogger.error('Verification error: $e', 'VerifyEmailPage', e);
      String errorMessage = "Verification failed. Please check your code and try again.";
      
      if (e is DioException) {
        final serverMessage = e.response?.data['message'];
        if (serverMessage != null) {
          errorMessage = serverMessage;
        } else if (e.message != null) {
          errorMessage = "Error: ${e.message}";
        }
      }
      
      setState(() => _msg = errorMessage);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resendCode() async {
    if (userEmail == null) return;

    setState(() {
      _loading = true;
      _msg = null;
    });

    try {
      final api = ref.read(apiClientProvider);
      final res = await api.resendVerificationCode(userEmail!);

      if (res.statusCode == 200 && res.data['success'] == true) {
        setState(() => _msg = "Verification code resent successfully!");
      } else {
        setState(() => _msg = res.data['message'] ?? "Failed to resend code");
      }
    } catch (e) {
      setState(() => _msg = "Error resending code. Please try again.");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Debug logging to see what's available in build
    AppLogger.debug(
      'VerifyEmailPage - build called, userEmail: $userEmail',
      'VerifyEmailPage',
    );
    AppLogger.debug(
      'VerifyEmailPage - widget.email: ${widget.email}',
      'VerifyEmailPage',
    );

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text("Verify Email"),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textPrimary,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppTheme.spacingXL),
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: AppTheme.neu.cardDecoration(borderRadius: 99),
                  child: const Icon(
                    Icons.mark_email_read_outlined,
                    size: 40,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spacingL),
              const Text(
                "Verification code sent to:",
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              Text(
                userEmail ?? 'Unknown email',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: AppTheme.spacingXL),

              SSTextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                hint: "Enter 6-digit code",
                label: "Verification Code",
                prefixIcon: Icons.lock_outline,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter the code';
                  }
                  if (value.length != 6 || !RegExp(r'^\d+$').hasMatch(value)) {
                    return 'Please enter a valid 6-digit code';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppTheme.spacingXL),

              SSButton.gradient(
                label: "Verify Email",
                onPressed: _loading ? null : _verify,
                isLoading: _loading,
                leadingIcon: Icons.verified_user,
              ),
              const SizedBox(height: AppTheme.spacingM),

              Center(
                child: TextButton(
                  onPressed: _loading ? null : _resendCode,
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text("Resend Code"),
                ),
              ),

              if (_msg != null) ...[
                const SizedBox(height: AppTheme.spacingL),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppTheme.spacingM),
                  decoration: BoxDecoration(
                    color: _msg!.contains("successfully") || _msg!.contains("✅")
                        ? AppTheme.successColor.withValues(alpha: 0.1)
                        : AppTheme.errorColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                    border: Border.all(
                      color:
                          _msg!.contains("successfully") || _msg!.contains("✅")
                          ? AppTheme.successColor
                          : AppTheme.errorColor,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    _msg!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
