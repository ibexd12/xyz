// lib/features/onboarding/pages/onboarding_page_1.dart
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/auth/logger.dart';

class OnboardingPage1 extends StatefulWidget {
  final VoidCallback onNext;
  final VoidCallback onSkip;

  const OnboardingPage1({Key? key, required this.onNext, required this.onSkip})
    : super(key: key);

  @override
  _OnboardingPage1State createState() => _OnboardingPage1State();
}

class _OnboardingPage1State extends State<OnboardingPage1>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _deviceController;
  late AnimationController _textController;

  late Animation<double> _topIconAnimation;
  late Animation<double> _deviceGridAnimation;
  late Animation<double> _textAnimation;
  late Animation<double> _buttonAnimation;

  late Animation<Offset> _leftDeviceSlide;
  late Animation<Offset> _rightDeviceSlide;
  late Animation<Offset> _bottomDeviceSlide;
  late Animation<double> _deviceScale;

  @override
  void initState() {
    super.initState();

    _mainController = AnimationController(
      duration: const Duration(milliseconds: 1200), // Reduced from 2000
      vsync: this,
    );

    _deviceController = AnimationController(
      duration: const Duration(milliseconds: 800), // Reduced from 1500
      vsync: this,
    );

    _textController = AnimationController(
      duration: const Duration(milliseconds: 600), // Reduced from 800
      vsync: this,
    );

    // Top icon animation
    _topIconAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: Interval(0.0, 0.3, curve: Curves.elasticOut),
      ),
    );

    // Device grid animation
    _deviceGridAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: Interval(0.2, 0.7, curve: Curves.easeOutBack),
      ),
    );

    // Device slide animations
    _leftDeviceSlide =
        Tween<Offset>(begin: const Offset(-2.0, 0.0), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _deviceController,
            curve: Interval(0.0, 0.6, curve: Curves.elasticOut),
          ),
        );

    _rightDeviceSlide =
        Tween<Offset>(begin: const Offset(2.0, 0.0), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _deviceController,
            curve: Interval(0.2, 0.8, curve: Curves.elasticOut),
          ),
        );

    _bottomDeviceSlide =
        Tween<Offset>(begin: const Offset(0.0, 2.0), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _deviceController,
            curve: Interval(0.4, 1.0, curve: Curves.elasticOut),
          ),
        );

    _deviceScale = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _deviceController, curve: Curves.elasticOut),
    );

    // Text and button animations
    _textAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _textController, curve: Curves.easeOut));

    _buttonAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: Interval(0.7, 1.0, curve: Curves.elasticOut),
      ),
    );

    // Start animations
    _startAnimations();
  }

  void _startAnimations() async {
    try {
      if (!mounted) return;
      AppLogger.debug('Starting onboarding page 1 animations', 'Onboarding');

      // Start all animations with proper mounted checks
      if (mounted && _mainController.isCompleted == false) {
        await _mainController.forward();
      }

      if (mounted && _deviceController.isCompleted == false) {
        await Future.delayed(const Duration(milliseconds: 200));
        await _deviceController.forward();
      }

      if (mounted && _textController.isCompleted == false) {
        await Future.delayed(const Duration(milliseconds: 200));
        await _textController.forward();
        AppLogger.debug('Onboarding page 1 animations completed', 'Onboarding');
      }
    } catch (e) {
      if (mounted) {
        AppLogger.error(
          'Animation error in onboarding page 1: $e',
          'Onboarding',
        );
      }
    }
  }

  @override
  void dispose() {
    try {
      // Reset and stop all animations before disposing
      if (_mainController.isAnimating) _mainController.stop();
      if (_deviceController.isAnimating) _deviceController.stop();
      if (_textController.isAnimating) _textController.stop();

      _mainController.reset();
      _deviceController.reset();
      _textController.reset();

      // Dispose controllers
      _mainController.dispose();
      _deviceController.dispose();
      _textController.dispose();

      AppLogger.debug('Onboarding page 1 animations disposed', 'Onboarding');
    } catch (e) {
      AppLogger.error('Error disposing onboarding page 1: $e', 'Onboarding');
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top section with progress dots and skip button
            _buildTopSection(),

            // Main content (scrollable to avoid overflow)
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.of(context).size.height - 200,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 16.0,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildTopIcon(),
                        const SizedBox(height: 32),
                        _buildDeviceGrid(),
                        const SizedBox(height: 32),
                        _buildTextContent(),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Next button
            _buildNextButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopSection() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 24,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppTheme.borderColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppTheme.borderColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: widget.onSkip,
            child: Text(
              'Skip',
              style: TextStyle(
                color: AppTheme.textTertiary,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopIcon() {
    return AnimatedBuilder(
      animation: _topIconAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _topIconAnimation.value,
          child: Opacity(
            opacity: _topIconAnimation.value.clamp(0.0, 1.0),
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.people, color: AppTheme.textPrimary, size: 32),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDeviceGrid() {
    return AnimatedBuilder(
      animation: _deviceGridAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _deviceGridAnimation.value,
          child: Opacity(
            opacity: _deviceGridAnimation.value.clamp(0.0, 1.0),
            child: SizedBox(width: MediaQuery.of(context).size.width * 0.6,
              height: 160,
              child: Stack(
                children: [
                  // Background card
                  Container(
                    width: MediaQuery.of(context).size.width * 0.6,
                    height: 160,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppTheme.surfaceColor,
                          AppTheme.backgroundColor,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),

                  // Top left device (blue)
                  Positioned(
                    top: 20,
                    left: 20,
                    child: SlideTransition(
                      position: _leftDeviceSlide,
                      child: ScaleTransition(
                        scale: _deviceScale,
                        child: _buildDevice(AppTheme.primaryColor),
                      ),
                    ),
                  ),

                  // Top right device (purple)
                  Positioned(
                    top: 20,
                    right: 20,
                    child: SlideTransition(
                      position: _rightDeviceSlide,
                      child: ScaleTransition(
                        scale: _deviceScale,
                        child: _buildDevice(AppTheme.accentColor),
                      ),
                    ),
                  ),

                  // Bottom center device with person icon (cyan)
                  Positioned(
                    bottom: 20,
                    left: 0,
                    right: 0,
                    child: SlideTransition(
                      position: _bottomDeviceSlide,
                      child: ScaleTransition(
                        scale: _deviceScale,
                        child: Center(
                          child: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: AppTheme.accentColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Icon(
                                  Icons.desktop_mac,
                                  color: Colors.white,
                                  size: 24,
                                ),
                                Positioned(
                                  top: 8,
                                  child: Container(
                                    width: 18,
                                    height: 18,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppTheme.accentColor,
                                        width: 2,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.person,
                                      color: AppTheme.accentColor,
                                      size: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDevice(Color color) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(Icons.desktop_mac, color: AppTheme.textPrimary, size: 20),
    );
  }

  Widget _buildTextContent() {
    return AnimatedBuilder(
      animation: _textAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - _textAnimation.value)),
          child: Opacity(
            opacity: _textAnimation.value.clamp(0.0, 1.0),
            child: Column(
              children: [
                Text(
                  'Stream anywhere on campus',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'Watch your favorite content with friends across\nthe campus network',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.textSecondary,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNextButton() {
    return AnimatedBuilder(
      animation: _buttonAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _buttonAnimation.value,
          child: Opacity(
            opacity: _buttonAnimation.value.clamp(0.0, 1.0),
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Container(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: widget.onNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                    padding: EdgeInsets.zero,
                  ),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Next',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward,
                            color: AppTheme.textPrimary,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
