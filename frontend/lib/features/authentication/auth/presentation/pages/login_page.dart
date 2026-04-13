import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// ignore: unused_import
import 'package:provider/provider.dart' as provider_package;
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
// ignore: unused_import
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/widgets.dart';
// ignore: unused_import
import '../../../../../core/auth/env.dart';
import '../providers/auth_provider.dart';
import 'signup_page.dart';
import 'forgot_password_page.dart';
// ignore: unused_import
import '../../../../../services/auth_service.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  final ValueNotifier<bool> _loadingNotifier = ValueNotifier(false);
  final ValueNotifier<bool> _googleLoadingNotifier = ValueNotifier(false);
  final ValueNotifier<String?> _messageNotifier = ValueNotifier(null);

  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  static const String _campusDomain = 'students.au.edu.pk';

  String _normalizeLoginIdentifier(String input) {
    final value = input.trim().toLowerCase();
    if (value.contains('@')) {
      return value;
    }
    return '$value@$_campusDomain';
  }

  bool _isValidCampusEmail(String value) {
    final campusEmailPattern = RegExp(r'^[a-zA-Z0-9]+@students\.au\.edu\.pk$');
    return campusEmailPattern.hasMatch(value.trim());
  }

  bool _isValidUsernameOrCampusEmail(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return false;

    if (trimmed.contains('@')) {
      return _isValidCampusEmail(trimmed);
    }

    final usernamePattern = RegExp(r'^[a-zA-Z0-9]+$');
    return usernamePattern.hasMatch(trimmed);
  }

  String _toUserFriendlyLoginError(Object error) {
    final raw = error.toString().toLowerCase();

    if (raw.contains('email or password is wrong') ||
        raw.contains('invalid email or password') ||
        raw.contains('unauthorized') ||
        raw.contains('401')) {
      return 'Email or password is wrong';
    }

    return 'Login failed. Please try again.';
  }

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOutCubic));
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _loadingNotifier.dispose();
    _googleLoadingNotifier.dispose();
    _messageNotifier.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    _loadingNotifier.value = true;
    _messageNotifier.value = null;

    try {
      final authNotifier = ref.read(authProvider.notifier);
      final normalizedEmail = _normalizeLoginIdentifier(_emailController.text);
      final userRole = await authNotifier.login(
        normalizedEmail,
        _passwordController.text.trim(),
        context,
      );

      _messageNotifier.value = "Login successful";

      if (mounted) {
        // Debug print removed

        // Route based on user role
        if (userRole == 2) {
          // Admin role
          // Debug print removed
          context.go('/dashboard');
        } else {
          // Regular user role
          // Debug print removed
          context.go('/user-dashboard');
        }
      }
    } catch (e) {
      final friendly = _toUserFriendlyLoginError(e);
      _messageNotifier.value = friendly;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendly),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) _loadingNotifier.value = false;
    }
  }

  Future<void> _googleLogin() async {
    _googleLoadingNotifier.value = true;
    _messageNotifier.value = null;

    try {
      final authNotifier = ref.read(authProvider.notifier);
      await authNotifier.googleLogin(context);

      _messageNotifier.value = "Google login successful";

      if (mounted) {
        // Check user role from SharedPreferences directly (more reliable than AuthService getter)
        final prefs = await SharedPreferences.getInstance();
        final userRole = prefs.getInt('userRole') ?? 1; // 1 = user, 2 = admin

        // Route based on user role
        if (userRole == 2) {
          // Admin role
          context.go('/dashboard');
        } else {
          // Regular user role
          context.go('/user-dashboard');
        }
      }
    } on PlatformException catch (e) {
      // Handle specific Google Sign-In errors
      String errorMessage = "Google Sign-In failed";
      if (e.code == "sign_in_failed") {
        if (e.message?.contains("10") == true) {
          errorMessage =
              "Google Sign-In configuration error. Please check your Firebase configuration.";
        } else if (e.message?.contains("12500") == true) {
          errorMessage =
              "Google Sign-In failed due to a network error. Please try again.";
        } else if (e.message?.contains("12501") == true) {
          errorMessage = "Google Sign-In canceled by user.";
        } else {
          errorMessage = "Google Sign-In failed: ${e.message}";
        }
      }
      _messageNotifier.value = errorMessage;
    } catch (e) {
      _messageNotifier.value = "Error: ${e.toString()}";
    } finally {
      if (mounted) _googleLoadingNotifier.value = false;
    }
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hintText,
    required IconData prefixIcon,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
  }) {
    return SSTextField(
      controller: controller,
      hint: hintText,
      prefixIcon: prefixIcon,
      obscureText: obscureText,
      suffixWidget: suffixIcon,
      keyboardType: keyboardType ?? TextInputType.text,
      validator: validator,
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 32),

                    // Neumorphic Logo
                    _buildLogo(),
                    const SizedBox(height: 48),

                    // Header
                    const Text(
                      'Welcome back',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Sign in to your SwiftShare account',
                      style: TextStyle(
                        fontSize: 15,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 36),

                    // Email — neumorphic inset
                    SSTextField(
                      controller: _emailController,
                      label: 'Username or Campus Email',
                      hint: 'e.g. fa22-bcs-001',
                      prefixIcon: Icons.person_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter username or campus email';
                        }
                        if (!_isValidUsernameOrCampusEmail(value)) {
                          return 'Use username or name@students.au.edu.pk';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Password — neumorphic inset
                    SSTextField(
                      controller: _passwordController,
                      label: 'Password',
                      hint: 'Enter your password',
                      prefixIcon: Icons.lock_outline_rounded,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _login(),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your password';
                        }
                        if (value.length < 8) {
                          return 'Password must be at least 8 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),

                    // Forgot password
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ForgotPasswordPage()),
                          );
                        },
                        child: Text(
                          'Forgot password?',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Sign In — clay button
                    ValueListenableBuilder<bool>(
                      valueListenable: _loadingNotifier,
                      builder: (context, loading, _) {
                        return SSButton.gradient(
                          label: 'Sign In',
                          onPressed: loading ? null : _login,
                          isLoading: loading,
                          leadingIcon: Icons.login_rounded,
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // Divider
                    const SSDividerWithText(),
                    const SizedBox(height: 24),

                    // Google — neumorphic secondary button
                    ValueListenableBuilder<bool>(
                      valueListenable: _loadingNotifier,
                      builder: (context, loading, _) {
                        return ValueListenableBuilder<bool>(
                          valueListenable: _googleLoadingNotifier,
                          builder: (context, googleLoading, _) {
                            return ClayButton.secondary(
                              text: 'Continue with Google',
                              onPressed: (loading || googleLoading) ? null : _googleLogin,
                              isLoading: googleLoading,
                              icon: SvgPicture.asset(
                                'assets/images/google_logo.svg',
                                width: 20,
                                height: 20,
                              ),
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 32),

                    // Sign up link
                    Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            "Don't have an account? ",
                            style: TextStyle(
                              color: AppTheme.textTertiary,
                              fontSize: 14,
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const SignupPage()),
                              );
                            },
                            child: Text(
                              'Sign up',
                              style: TextStyle(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Error / Success message
                    ValueListenableBuilder<String?>(
                      valueListenable: _messageNotifier,
                      builder: (context, message, _) {
                        if (message == null) return const SizedBox(height: 32);
                        final isSuccess = message.toLowerCase().contains('successful');
                        return Padding(
                          padding: const EdgeInsets.only(top: 24),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: (isSuccess ? AppTheme.successColor : AppTheme.errorColor)
                                  .withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(AppTheme.radiusM),
                              border: Border.all(
                                color: (isSuccess ? AppTheme.successColor : AppTheme.errorColor)
                                    .withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isSuccess ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                                  size: 18,
                                  color: isSuccess ? AppTheme.successColor : AppTheme.errorColor,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    message,
                                    style: TextStyle(
                                      color: isSuccess ? AppTheme.successColor : AppTheme.errorColor,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Row(
      children: [
        // Neumorphic logo container
        Container(
          width: 48,
          height: 48,
          decoration: AppTheme.neu.clayButton(borderRadius: 14),
          child: Stack(
            children: [
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: AppTheme.gradients.clayOverlay,
                  ),
                ),
              ),
              const Center(
                child: Text(
                  'S',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        const Text(
          'SwiftShare',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}
