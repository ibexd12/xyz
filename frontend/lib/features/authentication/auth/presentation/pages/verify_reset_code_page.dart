import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/widgets.dart';
import '../../../../../core/auth/logger.dart';
import '../providers/auth_provider.dart';
import 'package:dio/dio.dart';
import '../../../../../core/auth/env.dart';

class VerifyResetCodePage extends ConsumerStatefulWidget {
  final String email;
  const VerifyResetCodePage({super.key, required this.email});

  @override
  ConsumerState<VerifyResetCodePage> createState() =>
      _VerifyResetCodePageState();
}

class _VerifyResetCodePageState extends ConsumerState<VerifyResetCodePage> {
  final _codeController = TextEditingController();
  bool _loading = false;
  String? _msg;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  // Add network test function
  // ignore: unused_element
  Future<void> _testNetworkConnection() async {
    setState(() {
      _loading = true;
      _msg = "Testing network connection...";
    });

    try {
      // Test basic connectivity to your API server
      final dio = Dio();

      // Debug print removed

      // Try a simple GET request to see if server is reachable
      final response = await dio.get(
        '${Env.baseUrl}/health', // Or any simple endpoint
        options: Options(
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      // Debug print removed
      setState(
        () => _msg =
            "Network connection successful! Status: ${response.statusCode}",
      );
    } catch (e) {
      // Debug print removed
      setState(() => _msg = "Network test failed: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyCode() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() => _msg = "Please enter the reset code");
      return;
    }

    if (code.length != 6 || !RegExp(r'^\d+$').hasMatch(code)) {
      setState(() => _msg = "Please enter a valid 6-digit code");
      return;
    }

    setState(() {
      _loading = true;
      _msg = null;
    });
    try {
      final api = ref.read(apiClientProvider);

      // Debug logging before API call
      AppLogger.debug(
        'Password reset verification request - Email: ${widget.email}, Code: $code',
        'VerifyResetCode',
      );

      // Use specific password reset verification endpoint
      final res = await api.verifyPasswordResetCode(widget.email, code);

      // Comprehensive debug logging
      // Debug print removed
      // Debug print removed
      // Debug print removed
      // Debug print removed

      if (res.data is Map) {
        // Debug print removed
        // Debug print removed
      }

      AppLogger.info(
        'Password reset verification response: ${res.statusCode} - ${res.data}',
        'PasswordReset',
      );

      // Check for successful response - be more flexible with response format
      bool isSuccess = false;
      if (res.statusCode == 200) {
        if (res.data is Map) {
          // Check for explicit success field
          isSuccess =
              res.data['success'] == true ||
              res.data['status'] == 'success' ||
              res.data['valid'] == true;
          // If no explicit success field but 200 status, assume success
          if (!isSuccess &&
              !res.data.containsKey('success') &&
              !res.data.containsKey('error')) {
            isSuccess = true;
          }
        } else {
          // Non-map response with 200 status, assume success
          isSuccess = true;
        }
      }

      // Debug print removed

      if (isSuccess) {
        AppLogger.success(
          'Password reset code verified successfully',
          'PasswordReset',
        );
        if (!mounted) return;
        Navigator.pushNamed(
          context,
          '/reset-password',
          arguments: {'email': widget.email, 'code': code},
        );
      } else {
        String errorMsg = "Invalid or expired code";
        if (res.data is Map) {
          errorMsg = res.data['message'] ?? res.data['error'] ?? errorMsg;
        }
        AppLogger.info(
          'Password reset verification failed: $errorMsg',
          'VerifyResetCode',
        );
        setState(() => _msg = errorMsg);
      }
    } catch (e, stackTrace) {
      AppLogger.error(
        'Password reset verification exception: $e',
        'PasswordReset',
        e,
        stackTrace,
      );
      // Debug print removed
      // Debug print removed

      // More specific error handling
      String errorMessage = "Failed to verify code. Please try again.";

      if (e.toString().contains('SocketException') ||
          e.toString().contains('HandshakeException')) {
        errorMessage =
            "Network connection failed. Please check your internet connection and try again.";
      } else if (e.toString().contains('TimeoutException')) {
        errorMessage =
            "Request timed out. Please check your connection and try again.";
      } else if (e.toString().contains('404') ||
          e.toString().contains('Not Found')) {
        errorMessage = "API endpoint not found. Please contact support.";
      } else if (e.toString().contains('500') ||
          e.toString().contains('Internal Server Error')) {
        errorMessage = "Server error. Please try again later.";
      } else if (e.toString().contains('DioException')) {
        // Extract more details from Dio exception
        errorMessage =
            "API call failed: ${e.toString().replaceAll('Exception: ', '')}";
      }

      setState(() => _msg = errorMessage);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resendCode() async {
    setState(() {
      _loading = true;
      _msg = null;
    });

    try {
      final api = ref.read(apiClientProvider);
      final res = await api.resendPasswordResetCode(widget.email);

      if (res.statusCode == 200 && res.data['success'] == true) {
        setState(() => _msg = "Reset code resent successfully!");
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
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text("Verify Reset Code"),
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
                    Icons.pin_outlined,
                    size: 40,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spacingL),
              const Text(
                "Password reset code sent to:",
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

              SSTextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                hint: "Enter 6-digit code",
                label: "Reset Code",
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
                label: "Verify Code",
                onPressed: _loading ? null : _verifyCode,
                isLoading: _loading,
                leadingIcon: Icons.verified,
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
