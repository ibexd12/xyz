// lib/features/onboarding/onboarding_wrapper.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import '../../../core/auth/logger.dart';
// ignore: unused_import
import 'onboarding_flow.dart';

class OnboardingWrapper extends StatefulWidget {
  final Widget child;

  const OnboardingWrapper({Key? key, required this.child}) : super(key: key);

  @override
  _OnboardingWrapperState createState() => _OnboardingWrapperState();
}

class _OnboardingWrapperState extends State<OnboardingWrapper> {
  bool _isLoading = true;
  bool _hasSeenOnboarding = false;

  @override
  void initState() {
    super.initState();
    _checkOnboardingStatus();
  }

  Future<void> _checkOnboardingStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;

      if (mounted) {
        setState(() {
          _hasSeenOnboarding = hasSeenOnboarding;
          _isLoading = false;
        });
      }

      // If onboarding hasn't been seen, navigate to onboarding route
      if (!hasSeenOnboarding && mounted) {
        // Don't navigate immediately, let the build method handle it
      }
    } catch (e) {
      AppLogger.error('Onboarding wrapper error: $e', 'Onboarding');
      if (mounted) {
        setState(() {
          _hasSeenOnboarding = false; // Show onboarding if error
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF232323),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF6B73FF)),
        ),
      );
    }

    // Check if we're already on the onboarding route
    final currentPath = GoRouterState.of(context).uri.toString();

    // If onboarding hasn't been seen and we're not already on the onboarding route
    if (!_hasSeenOnboarding && currentPath != '/onboarding') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.go('/onboarding');
      });
    }

    // Always show the main app - routing will handle onboarding
    return widget.child;
  }
}
