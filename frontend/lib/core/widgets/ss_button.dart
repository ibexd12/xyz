import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Claymorphic button — primary CTA with inner gloss overlay.
///
/// Variants:
///   - [ClayButton] — Primary accent button
///   - [ClayButton.secondary] — Neumorphic raised button
///   - [ClayButton.outline] — Subtle outlined neumorphic
///   - [ClayButton.danger] — Destructive action (red)
class ClayButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final Widget? icon;
  final bool isLoading;
  final Color? color;
  final double height;
  final double borderRadius;
  final bool isSecondary;
  final bool isOutline;
  final bool fullWidth;

  const ClayButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.color,
    this.height = 54,
    this.borderRadius = 18,
    this.fullWidth = true,
  })  : isSecondary = false,
        isOutline = false;

  const ClayButton.secondary({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.color,
    this.height = 52,
    this.borderRadius = 18,
    this.fullWidth = true,
  })  : isSecondary = true,
        isOutline = false;

  const ClayButton.outline({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.color,
    this.height = 50,
    this.borderRadius = 16,
    this.fullWidth = true,
  })  : isSecondary = false,
        isOutline = true;

  factory ClayButton.danger({
    Key? key,
    required String text,
    VoidCallback? onPressed,
    Widget? icon,
    bool isLoading = false,
    bool fullWidth = true,
  }) =>
      ClayButton(key: key, text: text, onPressed: onPressed, icon: icon, isLoading: isLoading, color: AppTheme.errorColor, fullWidth: fullWidth);

  @override
  State<ClayButton> createState() => _ClayButtonState();
}

class _ClayButtonState extends State<ClayButton> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(duration: const Duration(milliseconds: 80), vsync: this);
    _scale = Tween(begin: 1.0, end: 0.96).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.isOutline
        ? Colors.transparent
        : widget.isSecondary
            ? AppTheme.cardColor
            : (widget.color ?? AppTheme.primaryColor);

    final textColor = widget.isSecondary || widget.isOutline
        ? AppTheme.textPrimary
        : Colors.white;

    final shadows = widget.isOutline
        ? <BoxShadow>[]
        : widget.isSecondary
            ? AppTheme.shadows.neuSm
            : AppTheme.shadows.neuBtn;

    final border = widget.isOutline
        ? Border.all(color: const Color(0x0AFFFFFF), width: 1.5)
        : widget.isSecondary
            ? Border.all(color: const Color(0x0AFFFFFF), width: 1)
            : null;

    Widget content;
    if (widget.isLoading) {
      content = SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2.5, color: textColor),
      );
    } else {
      final label = Text(
        widget.text,
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: textColor, letterSpacing: 0.2),
      );
      content = widget.icon != null
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [widget.icon!, const SizedBox(width: 10), label],
            )
          : label;
    }

    Widget btn = AnimatedBuilder(
      animation: _scale,
      builder: (_, child) => Transform.scale(scale: _scale.value, child: child),
      child: AnimatedContainer(
        duration: AppTheme.animFast,
        height: widget.height,
        width: widget.fullWidth ? double.infinity : null,
        padding: widget.fullWidth ? null : const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: _enabled ? bgColor : bgColor.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: border,
          boxShadow: _enabled ? shadows : null,
        ),
        child: Stack(
          children: [
            // Clay gloss overlay (only on primary variant)
            if (!widget.isSecondary && !widget.isOutline)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    gradient: AppTheme.gradients.clayOverlay,
                  ),
                ),
              ),
            Center(child: content),
          ],
        ),
      ),
    );

    return GestureDetector(
      onTapDown: _enabled ? (_) => _ctrl.forward() : null,
      onTapUp: _enabled ? (_) => _ctrl.reverse() : null,
      onTapCancel: _enabled ? () => _ctrl.reverse() : null,
      onTap: _enabled
          ? () {
              HapticFeedback.lightImpact();
              widget.onPressed!();
            }
          : null,
      child: btn,
    );
  }
}

// ─── Backward compat ───
class SSButton extends ClayButton {
  const SSButton({
    super.key,
    required super.text,
    super.onPressed,
    super.icon,
    super.isLoading,
    super.color,
    super.height,
    super.borderRadius,
    super.fullWidth,
  });

  /// Old .gradient constructor → maps to primary ClayButton.
  SSButton.gradient({
    Key? key,
    required String label,
    VoidCallback? onPressed,
    bool isLoading = false,
    IconData? leadingIcon,
  }) : super(
          key: key,
          text: label,
          onPressed: onPressed,
          isLoading: isLoading,
          icon: leadingIcon != null ? Icon(leadingIcon, size: 20, color: Colors.white) : null,
        );
}
