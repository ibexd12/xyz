import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/widgets.dart';
import '../providers/auth_provider.dart';

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _emailController = TextEditingController();
  bool _loading = false;
  String? _msg;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    return RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    ).hasMatch(email);
  }

  Future<void> _sendCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _msg = "Please enter your email address");
      return;
    }

    if (!_isValidEmail(email)) {
      setState(() => _msg = "Please enter a valid email address");
      return;
    }

    setState(() {
      _loading = true;
      _msg = null;
    });

    // Debug print removed
    // Debug print removed

    try {
      final api = ref.read(apiClientProvider);
      // Debug print removed

      final res = await api.sendPasswordResetCode(email);

      // Debug logging
      // Debug print removed
      // Debug print removed
      // Debug print removed

      // Check if the response is successful
      if (res.statusCode == 200 || res.statusCode == 201) {
        setState(
          () => _msg =
              "Reset code sent! Check your email or backend logs for the code.",
        );

        // Navigate to reset password page
        if (!mounted) return;
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          context.pushNamed('reset-password', extra: {'email': email});
        }
      } else {
        // Handle non-success status codes
        final errorMessage =
            res.data?['message'] ?? 'Failed to send reset code';
        // Debug print removed
        setState(() => _msg = errorMessage);
      }
    } catch (e) {
      // Debug print removed
      // Debug print removed
      // Debug print removed

      // Show the actual error to the user instead of hiding it
      setState(() => _msg = "Failed to send reset code: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text("Forgot Password"),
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
                    Icons.lock_reset,
                    size: 40,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spacingL),
              const Text(
                "Forgot your password?",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: AppTheme.spacingM),
              Text(
                "Enter your email address and we'll send you a code to reset your password.",
                style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: AppTheme.spacingXL),

              SSTextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                hint: "Enter your email address",
                label: "Email",
                prefixIcon: Icons.email_outlined,
              ),

              const SizedBox(height: AppTheme.spacingXL),

              SSButton.gradient(
                label: "Send Reset Code",
                onPressed: _loading ? null : _sendCode,
                isLoading: _loading,
                leadingIcon: Icons.send,
              ),

              if (_msg != null) ...[
                const SizedBox(height: AppTheme.spacingL),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppTheme.spacingM),
                  decoration: BoxDecoration(
                    color: _msg!.toLowerCase().contains("sent") ||
                            _msg!.toLowerCase().contains("exists")
                        ? AppTheme.successColor.withValues(alpha: 0.1)
                        : AppTheme.errorColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                    border: Border.all(
                      color: _msg!.toLowerCase().contains("sent") ||
                              _msg!.toLowerCase().contains("exists")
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

              const SizedBox(height: AppTheme.spacingXL),
              Center(
                child: TextButton(
                  onPressed: () => context.pushReplacementNamed('login'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text("Back to Login"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
