import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Empty state placeholder with icon, title, subtitle, and optional action.
class SSEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SSEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 36,
                color: AppTheme.textTertiary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textTertiary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(actionLabel!),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Status badge for tags, categories, or states.
class SSBadge extends StatelessWidget {
  final String label;
  final Color? color;
  final SSBadgeSize size;

  const SSBadge({
    super.key,
    required this.label,
    this.color,
    this.size = SSBadgeSize.md,
  });

  const SSBadge.success({super.key, required this.label, this.size = SSBadgeSize.md})
      : color = AppTheme.successColor;

  const SSBadge.warning({super.key, required this.label, this.size = SSBadgeSize.md})
      : color = AppTheme.warningColor;

  const SSBadge.error({super.key, required this.label, this.size = SSBadgeSize.md})
      : color = AppTheme.errorColor;

  const SSBadge.info({super.key, required this.label, this.size = SSBadgeSize.md})
      : color = AppTheme.infoColor;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.primaryColor;
    final isSmall = size == SSBadgeSize.sm;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? 6 : 10,
        vertical: isSmall ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(isSmall ? 4 : 6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: isSmall ? 10 : 12,
          fontWeight: FontWeight.w600,
          color: c,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

enum SSBadgeSize { sm, md }

/// Animated "or" divider for auth screens.
class SSDividerWithText extends StatelessWidget {
  final String text;

  const SSDividerWithText({super.key, this.text = 'or'});

  @override
  Widget build(BuildContext context) {
    final dividerColor = AppTheme.borderLight;
    final textColor = AppTheme.textTertiary;

    return Row(
      children: [
        Expanded(child: Divider(color: dividerColor, thickness: 0.5)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            text,
            style: TextStyle(
              color: textColor,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(child: Divider(color: dividerColor, thickness: 0.5)),
      ],
    );
  }
}
