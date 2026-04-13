import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// SwiftShare splash screen animation.
///
/// If [onAnimationComplete] is not provided, the screen navigates to `/login`
/// to preserve the existing project flow.
class SplashScreen extends StatefulWidget {
  final VoidCallback? onAnimationComplete;

  const SplashScreen({super.key, this.onAnimationComplete});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _c1Ctrl;
  late final AnimationController _c2Ctrl;
  late final AnimationController _c3Ctrl;

  late final Animation<double> _c1Slide;
  late final Animation<double> _c2Slide;
  late final Animation<double> _c3Slide;
  late final Animation<double> _c1Fade;
  late final Animation<double> _c2Fade;
  late final Animation<double> _c3Fade;

  late final AnimationController _badgeCtrl;
  late final Animation<double> _badgeScale;
  late final Animation<double> _badgeFade;

  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseScale;

  late final AnimationController _nameCtrl;
  late final Animation<double> _nameFade;

  late final AnimationController _fadeOutCtrl;
  late final Animation<double> _splashFade;

  static const _bg = Color(0xFF14080A);
  static const _accent = Color(0xFFE8593A);
  static const _accentDark = Color(0xFFC03A1F);

  @override
  void initState() {
    super.initState();

    _c1Ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _c1Slide = Tween<double>(begin: -22, end: 0).animate(
      CurvedAnimation(parent: _c1Ctrl, curve: Curves.easeOut),
    );
    _c1Fade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _c1Ctrl, curve: Curves.easeOut),
    );

    _c2Ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _c2Slide = Tween<double>(begin: -22, end: 0).animate(
      CurvedAnimation(parent: _c2Ctrl, curve: Curves.easeOut),
    );
    _c2Fade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _c2Ctrl, curve: Curves.easeOut),
    );

    _c3Ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _c3Slide = Tween<double>(begin: -22, end: 0).animate(
      CurvedAnimation(parent: _c3Ctrl, curve: Curves.easeOut),
    );
    _c3Fade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _c3Ctrl, curve: Curves.easeOut),
    );

    _badgeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _badgeScale = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _badgeCtrl, curve: Curves.elasticOut),
    );
    _badgeFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _badgeCtrl,
        curve: const Interval(0, 0.33, curve: Curves.easeOut),
      ),
    );

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _pulseScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.07), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.07, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _nameCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _nameFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _nameCtrl, curve: Curves.easeOut),
    );

    _fadeOutCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _splashFade = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(parent: _fadeOutCtrl, curve: Curves.easeOut),
    );

    _runSequence();
  }

  Future<void> _runSequence() async {
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;

    _c1Ctrl.forward();
    await Future.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;

    _c2Ctrl.forward();
    await Future.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;

    _c3Ctrl.forward();
    await Future.delayed(const Duration(milliseconds: 380));
    if (!mounted) return;

    _badgeCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;

    _pulseCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 260));
    if (!mounted) return;

    _nameCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;

    _fadeOutCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;

    if (widget.onAnimationComplete != null) {
      widget.onAnimationComplete!.call();
      return;
    }

    context.go('/login');
  }

  @override
  void dispose() {
    _c1Ctrl.dispose();
    _c2Ctrl.dispose();
    _c3Ctrl.dispose();
    _badgeCtrl.dispose();
    _pulseCtrl.dispose();
    _nameCtrl.dispose();
    _fadeOutCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: FadeTransition(
        opacity: _splashFade,
        child: Container(
          color: _bg,
          child: Center(
            child: ScaleTransition(
              scale: _pulseScale,
              child: SizedBox(
                width: 130,
                height: 160,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedBuilder(
                      animation: _c1Ctrl,
                      builder: (_, __) => Positioned.fill(
                        child: Transform.translate(
                          offset: Offset(_c1Slide.value, 0),
                          child: Opacity(
                            opacity: _c1Fade.value,
                            child: CustomPaint(
                              painter: _ChevronPainter(
                                offsetX: 4,
                                color: _accent.withValues(alpha: 0.22),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _c2Ctrl,
                      builder: (_, __) => Positioned.fill(
                        child: Transform.translate(
                          offset: Offset(_c2Slide.value, 0),
                          child: Opacity(
                            opacity: _c2Fade.value,
                            child: CustomPaint(
                              painter: _ChevronPainter(
                                offsetX: 22,
                                color: _accent.withValues(alpha: 0.55),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _c3Ctrl,
                      builder: (_, __) => Positioned.fill(
                        child: Transform.translate(
                          offset: Offset(_c3Slide.value, 0),
                          child: Opacity(
                            opacity: _c3Fade.value,
                            child: CustomPaint(
                              painter: _ChevronPainter(
                                offsetX: 40,
                                color: _accent,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _badgeCtrl,
                      builder: (_, __) => Positioned.fill(
                        child: Opacity(
                          opacity: _badgeFade.value,
                          child: Transform.scale(
                            scale: _badgeScale.value,
                            alignment: const Alignment(0.66, -0.63),
                            child: CustomPaint(
                              painter: _BadgePainter(
                                accent: _accent,
                                accentDark: _accentDark,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -28,
                      left: 0,
                      right: 0,
                      child: FadeTransition(
                        opacity: _nameFade,
                        child: const Text(
                          'SwiftShare',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _accent,
                            letterSpacing: 1.5,
                          ),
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
    );
  }
}

class _ChevronPainter extends CustomPainter {
  final double offsetX;
  final Color color;

  const _ChevronPainter({required this.offsetX, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final double sx = size.width / 130;
    final double sy = size.height / 130;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(offsetX * sx, 22 * sy)
      ..lineTo((offsetX + 30) * sx, 65 * sy)
      ..lineTo(offsetX * sx, 108 * sy)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_ChevronPainter old) =>
      old.offsetX != offsetX || old.color != color;
}

class _BadgePainter extends CustomPainter {
  final Color accent;
  final Color accentDark;

  const _BadgePainter({required this.accent, required this.accentDark});

  @override
  void paint(Canvas canvas, Size size) {
    final double sx = size.width / 130;
    final double sy = size.height / 130;

    final double cx = 108 * sx;
    final double cy = 24 * sy;
    final double r = 22 * sx;

    canvas.drawCircle(Offset(cx, cy), r, Paint()..color = accent);
    canvas.drawCircle(Offset(cx, cy), r - 4 * sx, Paint()..color = accentDark);

    final path = Path()
      ..moveTo(cx - 9 * sx, cy - 11 * sy)
      ..lineTo(cx - 9 * sx, cy + 11 * sy)
      ..lineTo(cx + 13 * sx, cy)
      ..close();

    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_BadgePainter old) =>
      old.accent != accent || old.accentDark != accentDark;
}
