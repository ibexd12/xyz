import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// User avatar with online indicator, fallback initials, and optional border.
class SSAvatar extends StatelessWidget {
  final String? imageUrl;
  final String name;
  final double size;
  final bool showOnline;
  final bool isOnline;
  final Color? borderColor;

  const SSAvatar({
    super.key,
    this.imageUrl,
    required this.name,
    this.size = 40,
    this.showOnline = false,
    this.isOnline = false,
    this.borderColor,
  });

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  Color get _bgColor {
    final hash = name.hashCode;
    final colors = [
      AppTheme.primaryColor,
      AppTheme.accentColor,
      AppTheme.successColor,
      AppTheme.warningColor,
      AppTheme.infoColor,
      const Color(0xFFE17055),
      const Color(0xFF6C5CE7),
      const Color(0xFFFD79A8),
    ];
    return colors[hash.abs() % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: borderColor != null
                  ? Border.all(color: borderColor!, width: 2)
                  : null,
            ),
            child: ClipOval(
              child: imageUrl != null && imageUrl!.isNotEmpty
                  ? Image.network(
                      imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _buildInitials(),
                    )
                  : _buildInitials(),
            ),
          ),
          if (showOnline)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: size * 0.3,
                height: size * 0.3,
                decoration: BoxDecoration(
                  color: isOnline ? AppTheme.successColor : AppTheme.textTertiary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    width: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInitials() {
    return Container(
      color: _bgColor,
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.38,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Overlapping row of avatars for group displays.
class SSAvatarGroup extends StatelessWidget {
  final List<String> names;
  final List<String?> imageUrls;
  final double size;
  final int maxDisplay;

  const SSAvatarGroup({
    super.key,
    required this.names,
    this.imageUrls = const [],
    this.size = 32,
    this.maxDisplay = 3,
  });

  @override
  Widget build(BuildContext context) {
    final displayCount = names.length > maxDisplay ? maxDisplay : names.length;
    final overflow = names.length - maxDisplay;

    return SizedBox(
      width: size + (displayCount - 1) * (size * 0.65) + (overflow > 0 ? size * 0.65 : 0),
      height: size,
      child: Stack(
        children: [
          for (int i = 0; i < displayCount; i++)
            Positioned(
              left: i * (size * 0.65),
              child: SSAvatar(
                name: names[i],
                imageUrl: i < imageUrls.length ? imageUrls[i] : null,
                size: size,
                borderColor: Theme.of(context).scaffoldBackgroundColor,
              ),
            ),
          if (overflow > 0)
            Positioned(
              left: displayCount * (size * 0.65),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceVariant,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '+$overflow',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: size * 0.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
