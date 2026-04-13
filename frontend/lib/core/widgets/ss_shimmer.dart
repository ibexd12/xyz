import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Neumorphic shimmer loading placeholder.
///
/// Displays a pulsing glow over a dark neumorphic surface.
class NeuShimmer extends StatefulWidget {
  final Widget child;
  final bool isLoading;

  const NeuShimmer({
    super.key,
    required this.child,
    this.isLoading = true,
  });

  /// Convenience: rectangular shimmer block.
  factory NeuShimmer.rect({
    Key? key,
    double? width,
    double height = 16,
    double borderRadius = 8,
    bool isLoading = true,
  }) {
    return NeuShimmer(
      key: key,
      isLoading: isLoading,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }

  /// Convenience: circular shimmer block.
  factory NeuShimmer.circle({
    Key? key,
    double size = 48,
    bool isLoading = true,
  }) {
    return NeuShimmer(
      key: key,
      isLoading: isLoading,
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: AppTheme.cardColor,
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  @override
  State<NeuShimmer> createState() => _NeuShimmerState();
}

class _NeuShimmerState extends State<NeuShimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(duration: const Duration(milliseconds: 1400), vsync: this)..repeat();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (!widget.isLoading) return widget.child;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.cardColor,
                AppTheme.cardColor.withValues(alpha: 0.60),
                AppTheme.surfaceColor,
                AppTheme.cardColor.withValues(alpha: 0.60),
                AppTheme.cardColor,
              ],
              stops: [0.0, _ctrl.value * 0.5, _ctrl.value, _ctrl.value + 0.2, 1.0].map((s) => s.clamp(0.0, 1.0)).toList(),
            ).createShader(bounds);
          },
          child: widget.child,
        );
      },
    );
  }
}

/// Card-shaped shimmer placeholder with neumorphic pressed style.
class NeuShimmerCard extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const NeuShimmerCard({
    super.key,
    this.width,
    this.height = 100,
    this.borderRadius = 20,
  });

  @override
  Widget build(BuildContext context) {
    return NeuShimmer(
      child: Container(
        width: width,
        height: height,
        decoration: AppTheme.neu.pressed(borderRadius: borderRadius),
      ),
    );
  }
}

// ─── Backward compat ───
typedef SSShimmer = NeuShimmer;
