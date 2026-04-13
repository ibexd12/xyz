import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/auth/logger.dart';

class OnboardingPage3 extends StatefulWidget {
  final VoidCallback onNext;
  final VoidCallback onSkip;

  const OnboardingPage3({Key? key, required this.onNext, required this.onSkip})
    : super(key: key);

  @override
  _OnboardingPage3State createState() => _OnboardingPage3State();
}

class _OnboardingPage3State extends State<OnboardingPage3>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _inputController;
  late AnimationController _textController;

  late Animation<double> _topIconAnimation;
  late Animation<double> _cardAnimation;
  late Animation<double> _inputAnimation;
  late Animation<double> _textAnimation;
  late Animation<double> _buttonAnimation;
  late Animation<Offset> _inputSlideAnimation;

  @override
  void initState() {
    super.initState();

    _mainController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _inputController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _textController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _topIconAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: Interval(0.0, 0.3, curve: Curves.elasticOut),
      ),
    );

    _cardAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: Interval(0.2, 0.7, curve: Curves.easeOutBack),
      ),
    );

    _inputAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _inputController, curve: Curves.elasticOut),
    );

    _inputSlideAnimation =
        Tween<Offset>(begin: Offset(0.0, 1.0), end: Offset.zero).animate(
          CurvedAnimation(parent: _inputController, curve: Curves.easeOutBack),
        );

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

    _startAnimations();
  }

  void _startAnimations() async {
    try {
      if (!mounted) return;
      AppLogger.debug('Starting onboarding page 3 animations', 'Onboarding');

      // Start all animations with proper mounted checks
      if (mounted && _mainController.isCompleted == false) {
        await _mainController.forward();
      }

      if (mounted && _inputController.isCompleted == false) {
        await Future.delayed(const Duration(milliseconds: 200));
        await _inputController.forward();
      }

      if (mounted && _textController.isCompleted == false) {
        await Future.delayed(const Duration(milliseconds: 200));
        await _textController.forward();
        AppLogger.debug('Onboarding page 3 animations completed', 'Onboarding');
      }
    } catch (e) {
      if (mounted) {
        AppLogger.error(
          'Animation error in onboarding page 3: $e',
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
      if (_inputController.isAnimating) _inputController.stop();
      if (_textController.isAnimating) _textController.stop();

      _mainController.reset();
      _inputController.reset();
      _textController.reset();

      // Dispose controllers
      _mainController.dispose();
      _inputController.dispose();
      _textController.dispose();

      AppLogger.debug('Onboarding page 3 animations disposed', 'Onboarding');
    } catch (e) {
      AppLogger.error('Error disposing onboarding page 3: $e', 'Onboarding');
    }
    super.dispose();
  }

  void _handleGetStarted() {
    AppLogger.debug(
      'Get Started button pressed on onboarding page 3',
      'Onboarding',
    );
    widget.onNext(); // no validation, just continue
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopSection(),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.of(context).size.height - 200,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildTopIcon(),
                        const SizedBox(height: 32),
                        _buildEmailCard(),
                        const SizedBox(height: 40),
                        _buildTextContent(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _buildGetStartedButton(),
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
                _dot(false),
                const SizedBox(width: 8),
                _dot(false),
                const SizedBox(width: 8),
                _dot(true),
              ],
            ),
          ),
          GestureDetector(
            onTap: widget.onSkip,
            child: Text(
              'Skip',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dot(bool isActive) {
    return Container(
      width: isActive ? 24 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: isActive ? AppTheme.primaryColor : AppTheme.borderColor,
        borderRadius: BorderRadius.circular(4),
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
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(Icons.person_add, color: AppTheme.textPrimary, size: 32),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmailCard() {
    return AnimatedBuilder(
      animation: _cardAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _cardAnimation.value,
          child: Opacity(
            opacity: _cardAnimation.value.clamp(0.0, 1.0),
            child: Container(
              width: MediaQuery.of(context).size.width * 0.7,
              height: 160,
              decoration: BoxDecoration(
                gradient: AppTheme.surfaceGradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Center(
                child: SlideTransition(
                  position: _inputSlideAnimation,
                  child: ScaleTransition(
                    scale: _inputAnimation,
                    child: Icon(
                      Icons.email_outlined,
                      color: AppTheme.textPrimary,
                      size: 48,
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
                  'Stay connected',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 16),
                Text(
                  'Get started quickly and enjoy streaming\nwithout interruptions.',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 16,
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

  Widget _buildGetStartedButton() {
    return AnimatedBuilder(
      animation: _buttonAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _buttonAnimation.value,
          child: Opacity(
            opacity: _buttonAnimation.value.clamp(0.0, 1.0),
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _handleGetStarted,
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
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Get Started',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(width: 8),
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
