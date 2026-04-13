import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Neumorphic card — the core visual building block.
///
/// Variants:
///   - [NeuCard] — Standard raised neumorphic card
///   - [NeuCard.pressed] — Inset/pressed appearance
///   - [NeuCard.flat] — Minimal, no shadow
///   - [NeuCard.interactive] — Tap-responsive with press animation
class NeuCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final VoidCallback? onTap;
  final Color? color;
  final double borderRadius;
  final bool isPressed;
  final bool showShadow;

  const NeuCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.color,
    this.borderRadius = 20,
    this.isPressed = false,
    this.showShadow = true,
  });

  const NeuCard.pressed({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.color,
    this.borderRadius = 14,
  })  : isPressed = true,
        showShadow = true;

  const NeuCard.flat({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.color,
    this.borderRadius = 20,
  })  : isPressed = false,
        showShadow = false;

  const NeuCard.interactive({
    super.key,
    required this.child,
    required this.onTap,
    this.padding,
    this.margin,
    this.color,
    this.borderRadius = 20,
  })  : isPressed = false,
        showShadow = true;

  @override
  Widget build(BuildContext context) {
    BoxDecoration decoration;
    if (!showShadow) {
      decoration = BoxDecoration(
        color: color ?? AppTheme.cardColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: const Color(0x08FFFFFF), width: 1),
      );
    } else if (isPressed) {
      decoration = AppTheme.neu.pressed(color: color, borderRadius: borderRadius);
    } else {
      decoration = AppTheme.neu.cardDecoration(color: color, borderRadius: borderRadius);
    }

    Widget card = AnimatedContainer(
      duration: AppTheme.animFast,
      padding: padding ?? const EdgeInsets.all(16),
      margin: margin,
      decoration: decoration,
      child: child,
    );

    if (onTap != null) {
      card = _PressableCard(onTap: onTap!, child: card);
    }

    return card;
  }
}

class _PressableCard extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const _PressableCard({required this.child, required this.onTap});

  @override
  State<_PressableCard> createState() => _PressableCardState();
}

class _PressableCardState extends State<_PressableCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(duration: const Duration(milliseconds: 100), vsync: this);
    _scale = Tween(begin: 1.0, end: 0.97).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) => _ctrl.reverse(),
      onTapCancel: () => _ctrl.reverse(),
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      child: AnimatedBuilder(
        animation: _scale,
        builder: (context, child) => Transform.scale(scale: _scale.value, child: child),
        child: widget.child,
      ),
    );
  }
}

/// Stat display card with neumorphic styling.
class NeuStatCard extends StatelessWidget {
  final String label;
  final String value;
  final Widget icon;
  final Color? iconColor;
  final VoidCallback? onTap;

  const NeuStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.iconColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = iconColor ?? AppTheme.primaryColor;
    return NeuCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ColorFiltered(
            colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
            child: icon,
          ),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
          const SizedBox(height: 3),
          Text(
            label.toUpperCase(),
            style: const TextStyle(fontSize: 9, color: AppTheme.textTertiary, letterSpacing: 1.0, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Neumorphic badge — small colored tag.
class NeuBadge extends StatelessWidget {
  final String text;
  final Color color;
  const NeuBadge({super.key, required this.text, this.color = AppTheme.accentColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.4),
      ),
    );
  }
}

// ─── Backward compatibility aliases ───
typedef SSCard = NeuCard;
typedef SSStatCard = NeuStatCard;
