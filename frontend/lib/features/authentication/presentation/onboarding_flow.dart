// lib/features/onboarding/onboarding_flow.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart'; // FIXED: Add go_router import
import '../../../core/theme/app_theme.dart';
import '../../../core/auth/logger.dart';
// Remove unused login_page import
import 'pages/onboarding_page_1.dart';
import 'pages/onboarding_page_2.dart';
import 'pages/onboarding_page_3.dart';

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});

  @override
  _OnboardingFlowState createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isNavigating = false; // Prevent rapid navigation

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    try {
      AppLogger.debug('Completing onboarding...', 'Onboarding');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('has_seen_onboarding', true);
      AppLogger.success('Onboarding preference saved', 'Onboarding');

      if (mounted) {
        // FIXED: Use GoRouter to navigate to login instead of MaterialPageRoute
        context.go('/login');
      }
    } catch (e) {
      AppLogger.error('Onboarding completion error: $e', 'Onboarding', e);
      // Still navigate even if saving preference fails
      if (mounted) {
        context.go('/login');
      }
    }
  }

  void _nextPage() {
    try {
      if (_isNavigating || !mounted)
        return; // Prevent rapid taps and disposed widgets
      _isNavigating = true;

      if (_currentPage < 2) {
        _pageController
            .nextPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            )
            .then((_) {
              if (mounted) {
                _isNavigating = false;
              }
            })
            .catchError((error) {
              AppLogger.error(
                'Error during page navigation: $error',
                'Onboarding',
              );
              if (mounted) {
                _isNavigating = false;
              }
            });
      } else {
        _completeOnboarding();
      }
    } catch (e) {
      AppLogger.error('Error navigating to next page: $e', 'Onboarding');
      if (mounted) {
        _isNavigating = false;
        // Still try to complete onboarding if error occurs on last page
        if (_currentPage >= 2) {
          _completeOnboarding();
        }
      }
    }
  }

  void _skipOnboarding() {
    if (_isNavigating || !mounted) return;
    _isNavigating = true;
    _completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Builder(
        builder: (context) {
          try {
            return PageView(
              controller: _pageController,
              physics:
                  const NeverScrollableScrollPhysics(), // Prevent manual swiping
              onPageChanged: (int page) {
                if (mounted) {
                  setState(() {
                    _currentPage = page;
                  });
                }
              },
              children: [
                OnboardingPage1(onNext: _nextPage, onSkip: _skipOnboarding),
                OnboardingPage2(onNext: _nextPage, onSkip: _skipOnboarding),
                OnboardingPage3(onNext: _nextPage, onSkip: _skipOnboarding),
              ],
            );
          } catch (e) {
            AppLogger.error(
              'Onboarding PageView build error: $e',
              'Onboarding',
            );
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: AppTheme.errorColor,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Error loading onboarding',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$e',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _skipOnboarding,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: AppTheme.textPrimary,
                    ),
                    child: const Text('Continue to Login'),
                  ),
                ],
              ),
            );
          }
        },
      ),
    );
  }
}
