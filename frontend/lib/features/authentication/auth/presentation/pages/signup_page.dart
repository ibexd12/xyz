import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as provider_package;
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/widgets.dart';
import '../../../../../core/auth/env.dart';
import '../../../../../core/auth/logger.dart';
import '../providers/auth_provider.dart';
import 'login_page.dart';
import '../../../../../services/auth_service.dart';

class SignupPage extends ConsumerStatefulWidget {
  const SignupPage({super.key});

  @override
  ConsumerState<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends ConsumerState<SignupPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final ValueNotifier<bool> _loadingNotifier = ValueNotifier(false);
  final ValueNotifier<bool> _googleLoadingNotifier = ValueNotifier(false);
  final ValueNotifier<String?> _messageNotifier = ValueNotifier(null);
  final ValueNotifier<String> _passwordStrengthNotifier = ValueNotifier('');
  final ValueNotifier<Color> _passwordStrengthColorNotifier = ValueNotifier(AppTheme.textTertiary);

  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _loadingNotifier.dispose();
    _googleLoadingNotifier.dispose();
    _messageNotifier.dispose();
    _passwordStrengthNotifier.dispose();
    _passwordStrengthColorNotifier.dispose();
    super.dispose();
  }

  void _validateEmailRealTime(String value) {
    // validation handled inline by SSTextField validator
  }

  void _checkPasswordStrength(String password) {
    if (password.isEmpty) {
      _passwordStrengthNotifier.value = '';
      _passwordStrengthColorNotifier.value = AppTheme.textTertiary;
      return;
    }

    int score = 0;
    
    // Length check
    if (password.length >= 8) score++;
    if (password.length >= 12) score++;
    
    // Character type checks
    if (RegExp(r'[A-Z]').hasMatch(password)) score++;
    if (RegExp(r'[a-z]').hasMatch(password)) score++;
    if (RegExp(r'[0-9]').hasMatch(password)) score++;
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password)) score++;
    
    if (score <= 2) {
      _passwordStrengthNotifier.value = 'Weak';
      _passwordStrengthColorNotifier.value = AppTheme.errorColor;
    } else if (score <= 4) {
      _passwordStrengthNotifier.value = 'Normal';
      _passwordStrengthColorNotifier.value = AppTheme.warningColor;
    } else {
      _passwordStrengthNotifier.value = 'Strong';
      _passwordStrengthColorNotifier.value = AppTheme.successColor;
    }
  }

  Future<void> _signup() async {
    if (!_formKey.currentState!.validate()) return;

    _loadingNotifier.value = true;
    _messageNotifier.value = null;

    try {
      // Step 1: Send verification code first
      AppLogger.debug(
        'Sending verification code to email: ${_emailController.text.trim()}',
        'SignupPage',
      );
      final api = ref.read(apiClientProvider);

      final verificationRes = await api.sendVerificationCode(
        _emailController.text.trim(),
      );

      if (verificationRes.statusCode == 200 &&
          verificationRes.data['success'] == true) {
        _messageNotifier.value = "Verification code sent! Please check your email.";

        AppLogger.success('Verification code sent successfully', 'SignupPage');

        // Navigate to verification page with user data
        if (mounted) {
          // FIXED: Use GoRouter's context.pushNamed instead of Navigator.pushNamed
          context.pushNamed(
            'verify-email',
            extra: {
              'email': _emailController.text.trim(),
              'fullName': _fullNameController.text.trim(),
              'password': _passwordController.text.trim(),
              'confirmPassword': _confirmPasswordController.text.trim(),
              'isSignup': true, // Flag to indicate this is for signup flow
            },
          );
        }
      } else {
        _messageNotifier.value =
            "Failed to send verification code: ${verificationRes.data['message'] ?? 'Unknown error'}";
      }
    } catch (e) {
      AppLogger.error('Send verification code error: $e', 'SignupPage', e);
      _messageNotifier.value = "Error sending verification code: ${e.toString()}";
    } finally {
      _googleLoadingNotifier.value = false;
    }
  }

  Future<void> _googleSignup() async {
    _googleLoadingNotifier.value = true;
    _messageNotifier.value = null;

    try {
      final googleSignIn = GoogleSignIn(
        serverClientId: Env.googleWebClientId,
        scopes: ['email', 'profile'],
      );

      // Sign out any existing user first to avoid conflicts
      await googleSignIn.signOut();

      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        _messageNotifier.value = "Google signup cancelled";
        return;
      }

      // Validate email domain
      if (!googleUser.email.endsWith('@students.au.edu.pk')) {
        await googleSignIn.signOut();
        _messageNotifier.value = "Only campus emails (@students.au.edu.pk) are allowed";
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final String? idToken = googleAuth.idToken;

      if (idToken == null) {
        _messageNotifier.value = "Failed to retrieve Google ID token";
        return;
      }

      final api = ref.read(apiClientProvider);
      final storage = ref.read(tokenStorageProvider);

      final res = await api.googleSignup(idToken);

      if (res.statusCode == 200 && res.data['success'] == true) {
        _messageNotifier.value = "Google signup successful";

        final data = res.data['data'] ?? {};
        if (data['token'] != null && data['refreshToken'] != null) {
          await storage.saveTokens(
            data['token'],
            data['refreshToken'],
          );

          if (mounted) {
            // Update AuthService with user data
            final fullName =
                data['userName'] ??
                data['name'] ??
                googleUser.displayName ??
                googleUser.email.split('@')[0];
            final authService = provider_package.Provider.of<AuthService>(
              context,
              listen: false,
            );
            authService.updateUserData(fullName, googleUser.email);

            // Check user role from response
            final userRole = data['role'] ?? 1; // 1 = user, 2 = admin

            // Route based on user role
            if (userRole == 2) {
              // Admin role
              context.pushNamed('dashboard');
            } else {
              // Regular user role
              context.pushNamed('user-dashboard');
            }
          }
        }
      } else {
        _messageNotifier.value =
            "Google signup failed: ${res.data['message'] ?? 'Unknown'}";
      }
    } on PlatformException catch (e) {
      // Handle specific Google Sign-In errors
      String errorMessage = "Google Sign-Up failed";
      if (e.code == "sign_in_failed") {
        if (e.message?.contains("10") == true) {
          errorMessage =
              "Google Sign-Up configuration error. Please check your Firebase configuration.";
        } else if (e.message?.contains("12500") == true) {
          errorMessage =
              "Google Sign-Up failed due to a network error. Please try again.";
        } else if (e.message?.contains("12501") == true) {
          errorMessage = "Google Sign-Up canceled by user.";
        } else {
          errorMessage = "Google Sign-Up failed: ${e.message}";
        }
      }
      _messageNotifier.value = errorMessage;
    } catch (e) {
      _messageNotifier.value = "Error: ${e.toString()}";
    } finally {
      _loadingNotifier.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: Column(
            children: [
              // Top bar with back button + neumorphic logo
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.textPrimary),
                      onPressed: () => context.pop(),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: AppTheme.neu.clayButton(borderRadius: 10),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                gradient: AppTheme.gradients.clayOverlay,
                              ),
                            ),
                          ),
                          const Center(
                            child: Text('S', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'SwiftShare',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                    ),
                  ],
                ),
              ),

              // Scrollable content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        const Text(
                          'Create account',
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppTheme.textPrimary, letterSpacing: -0.5),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Join SwiftShare to start streaming',
                          style: TextStyle(fontSize: 15, color: AppTheme.textSecondary),
                        ),
                        const SizedBox(height: 28),

                        // Full name
                        SSTextField(
                          controller: _fullNameController,
                          label: 'Full Name',
                          hint: 'Enter your full name',
                          prefixIcon: Icons.person_outline_rounded,
                          textInputAction: TextInputAction.next,
                          validator: (value) =>
                              value == null || value.trim().isEmpty ? 'Enter your name' : null,
                        ),
                        const SizedBox(height: 16),

                        // Campus email
                        SSTextField(
                          controller: _emailController,
                          label: 'Campus Email',
                          hint: 'name@students.au.edu.pk',
                          prefixIcon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Enter your campus email';
                            }
                            final campusEmailPattern = RegExp(
                              r'^[a-zA-Z0-9]+@students\.au\.edu\.pk$',
                            );
                            if (!campusEmailPattern.hasMatch(value.trim())) {
                              return 'Please enter a valid campus email address';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Password
                        SSTextField(
                          controller: _passwordController,
                          label: 'Password',
                          hint: 'Min 8 chars, uppercase, number, special',
                          prefixIcon: Icons.lock_outline_rounded,
                          obscureText: true,
                          textInputAction: TextInputAction.next,
                          onChanged: (value) => _checkPasswordStrength(value),
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Enter your password';
                            if (value.length < 8) return 'At least 8 characters';
                            if (!RegExp(r'[A-Z]').hasMatch(value)) return 'Need at least one uppercase letter';
                            if (!RegExp(r'[a-z]').hasMatch(value)) return 'Need at least one lowercase letter';
                            if (!RegExp(r'[0-9]').hasMatch(value)) return 'Need at least one number';
                            if (!RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(value)) {
                              return 'Need at least one special character';
                            }
                            return null;
                          },
                        ),

                        // Password strength
                        ValueListenableBuilder<String>(
                          valueListenable: _passwordStrengthNotifier,
                          builder: (context, strength, _) {
                            if (strength.isEmpty) return const SizedBox(height: 16);
                            return ValueListenableBuilder<Color>(
                              valueListenable: _passwordStrengthColorNotifier,
                              builder: (context, color, _) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 10, bottom: 6),
                                  child: Row(
                                    children: [
                                      // Strength bars
                                      ...List.generate(3, (i) {
                                        final active = (strength == 'Weak' && i == 0) ||
                                            (strength == 'Normal' && i <= 1) ||
                                            (strength == 'Strong');
                                        return Expanded(
                                          child: Container(
                                            height: 3,
                                            margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                                            decoration: BoxDecoration(
                                              color: active ? color : AppTheme.borderColor,
                                              borderRadius: BorderRadius.circular(2),
                                            ),
                                          ),
                                        );
                                      }),
                                      const SizedBox(width: 10),
                                      Text(
                                        strength,
                                        style: TextStyle(
                                          color: color,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),

                        // Confirm password
                        SSTextField(
                          controller: _confirmPasswordController,
                          label: 'Confirm Password',
                          hint: 'Re-enter your password',
                          prefixIcon: Icons.lock_outline_rounded,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _signup(),
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Confirm your password';
                            if (value != _passwordController.text) return 'Passwords do not match';
                            return null;
                          },
                        ),
                        const SizedBox(height: 24),

                        // Create Account button
                        ValueListenableBuilder<bool>(
                          valueListenable: _loadingNotifier,
                          builder: (context, loading, _) {
                            return SSButton.gradient(
                              label: 'Create Account',
                              onPressed: loading ? null : _signup,
                              isLoading: loading,
                              leadingIcon: Icons.person_add_alt_1_rounded,
                            );
                          },
                        ),
                        const SizedBox(height: 20),

                        // Divider
                        const SSDividerWithText(),
                        const SizedBox(height: 20),

                        // Google signup — neumorphic secondary
                        ValueListenableBuilder<bool>(
                          valueListenable: _loadingNotifier,
                          builder: (context, loading, _) {
                            return ValueListenableBuilder<bool>(
                              valueListenable: _googleLoadingNotifier,
                              builder: (context, googleLoading, _) {
                                return ClayButton.secondary(
                                  text: 'Sign up with Google',
                                  onPressed: (loading || googleLoading) ? null : _googleSignup,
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
                        const SizedBox(height: 24),

                        // Sign in link
                        Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Already have an account? ',
                                style: TextStyle(color: AppTheme.textTertiary, fontSize: 14),
                              ),
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const LoginPage()),
                                  );
                                },
                                child: Text(
                                  'Sign in',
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

                        // Message
                        ValueListenableBuilder<String?>(
                          valueListenable: _messageNotifier,
                          builder: (context, message, _) {
                            if (message == null) return const SizedBox(height: 32);
                            final isSuccess = message.toLowerCase().contains('successful') ||
                                message.toLowerCase().contains('verification code sent');
                            return Padding(
                              padding: const EdgeInsets.only(top: 20),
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
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
