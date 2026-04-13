import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/widgets.dart';
import '../providers/auth_provider.dart';
// ignore: unused_import
import 'package:dio/dio.dart';
// ignore: unused_import
import '../../../../../core/auth/env.dart';

class ResetPasswordPage extends ConsumerStatefulWidget {
  final String email;
  const ResetPasswordPage({super.key, required this.email});

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _codeController = TextEditingController();
  final _newPass = TextEditingController();
  final _confirmPass = TextEditingController();

  bool _loading = false;
  String? _msg;
  bool _obscure1 = true;
  bool _obscure2 = true;

  @override
  void dispose() {
    _codeController.dispose();
    _newPass.dispose();
    _confirmPass.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    final code = _codeController.text.trim();

    if (code.isEmpty) {
      setState(() => _msg = "Please enter the verification code");
      return;
    }

    if (code.length != 6 || !RegExp(r'^\d+$').hasMatch(code)) {
      setState(() => _msg = "Please enter a valid 6-digit code");
      return;
    }

    final newPass = _newPass.text;
    final confirmPass = _confirmPass.text;

    if (newPass.isEmpty) {
      setState(() => _msg = "Please enter a new password");
      return;
    }

    if (newPass.length < 6) {
      setState(() => _msg = "Password must be at least 6 characters");
      return;
    }

    if (newPass != confirmPass) {
      setState(() => _msg = "Passwords do not match");
      return;
    }

    setState(() {
      _loading = true;
      _msg = null;
    });

    try {
      final api = ref.read(apiClientProvider);
      final res = await api.resetPassword(widget.email, code, newPass);

      if (res.statusCode == 200 && res.data['success'] == true) {
        setState(() => _msg = "Password reset successfully!");

        // Wait a bit then navigate to login
        if (mounted) {
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) {
            context.go('/login');
          }
        }
      } else {
        setState(
          () => _msg = res.data['message'] ?? "Failed to reset password",
        );
      }
    } catch (e) {
      setState(() => _msg = "Error: ${e.toString()}");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text("Reset Password"),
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
                "Reset password for:",
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              Text(
                widget.email,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: AppTheme.spacingXL),

              // Code input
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
              const SizedBox(height: AppTheme.spacingM),

              // New password input
              SSTextField(
                controller: _newPass,
                obscureText: true,
                hint: "New password",
                label: "New Password",
                prefixIcon: Icons.lock_outline,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a new password';
                  }
                  if (value.length < 6) {
                    return 'Password must be at least 6 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppTheme.spacingM),

              // Confirm password input
              SSTextField(
                controller: _confirmPass,
                obscureText: true,
                hint: "Confirm new password",
                label: "Confirm Password",
                prefixIcon: Icons.lock_outline,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please confirm your new password';
                  }
                  if (value != _newPass.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppTheme.spacingXL),

              // Reset button
              SSButton.gradient(
                label: "Reset Password",
                onPressed: _loading ? null : _reset,
                isLoading: _loading,
                leadingIcon: Icons.lock_reset,
              ),

              // Message display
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
