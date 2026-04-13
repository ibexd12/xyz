import 'package:flutter/material.dart';
import '../../data/models/hls_video_info.dart';
import '../../../../core/theme/app_theme.dart';

/// Bottom sheet for selecting video quality
class QualitySelectorSheet extends StatelessWidget {
  final List<QualityOption> qualities;
  final String? currentQuality;
  final bool isAdaptiveMode;
  final Function(String quality) onQualitySelected;
  final VoidCallback onAdaptiveModeSelected;

  const QualitySelectorSheet({
    super.key,
    required this.qualities,
    required this.currentQuality,
    required this.isAdaptiveMode,
    required this.onQualitySelected,
    required this.onAdaptiveModeSelected,
  });

  @override
  Widget build(BuildContext context) {
    // Sort qualities by priority (highest first)
    final sortedQualities = List<QualityOption>.from(qualities)
      ..sort((a, b) => b.priority.compareTo(a.priority));

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.surfaceColor,
            AppTheme.cardColor,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusXL),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(
                top: AppTheme.spacingM,
                bottom: AppTheme.spacingS,
              ),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.textTertiary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Title with gradient
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingL,
                vertical: AppTheme.spacingM,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppTheme.spacingS),
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(AppTheme.radiusM),
                    ),
                    child: const Icon(
                      Icons.high_quality,
                      color: AppTheme.textPrimary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingM),
                  Expanded(
                    child: Text(
                      'Video Quality',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            // Divider with gradient
            Container(
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: AppTheme.spacingL),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryColor.withValues(alpha: 0.3),
                    AppTheme.primaryColorEnd.withValues(alpha: 0.3),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppTheme.spacingM),

            // Scrollable quality options to prevent overflow
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Auto option
                    _buildQualityOption(
                      context: context,
                      title: 'Auto',
                      subtitle: 'Adjust quality based on connection',
                      isSelected: isAdaptiveMode,
                      onTap: () {
                        onAdaptiveModeSelected();
                        // Navigator.pop is handled by parent callback
                      },
                      icon: Icons.auto_awesome,
                      isAutoMode: true,
                    ),

                    // Quality options
                    ...sortedQualities.map((quality) {
                      final isSelected =
                          !isAdaptiveMode && currentQuality == quality.resolution;

                      return _buildQualityOption(
                        context: context,
                        title: quality.displayName,
                        subtitle: '${quality.displayBitrate} • ${quality.displaySize}',
                        isSelected: isSelected,
                        onTap: () {
                          onQualitySelected(quality.resolution);
                          // Navigator.pop is handled by parent callback
                        },
                        icon: _getQualityIcon(quality.resolution),
                        isAutoMode: false,
                      );
                    }),

                    const SizedBox(height: AppTheme.spacingL),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQualityOption({
    required BuildContext context,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
    required IconData icon,
    required bool isAutoMode,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingM,
        vertical: AppTheme.spacingXS,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          child: AnimatedContainer(
            duration: AppTheme.fastAnimationDuration,
            padding: const EdgeInsets.all(AppTheme.spacingM),
            decoration: BoxDecoration(
              gradient: isSelected ? AppTheme.primaryGradient : null,
              color: isSelected
                  ? null
                  : AppTheme.surfaceColor.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              border: Border.all(
                color: isSelected
                    ? Colors.transparent
                    : AppTheme.borderColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                // Icon with background
                Container(
                  padding: const EdgeInsets.all(AppTheme.spacingS),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.2)
                        : AppTheme.cardColor,
                    borderRadius: BorderRadius.circular(AppTheme.radiusS),
                  ),
                  child: Icon(
                    icon,
                    color:
                        isSelected ? AppTheme.textPrimary : AppTheme.primaryColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingM),
                // Text content with proper overflow handling
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: AppTheme.textPrimary,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w600,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isSelected
                                  ? AppTheme.textPrimary.withValues(alpha: 0.8)
                                  : AppTheme.textSecondary,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTheme.spacingS),
                // Check icon
                AnimatedScale(
                  scale: isSelected ? 1.0 : 0.0,
                  duration: AppTheme.fastAnimationDuration,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      color: AppTheme.textPrimary,
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _getQualityIcon(String quality) {
    switch (quality) {
      case '1080p':
        return Icons.hd;
      case '720p':
        return Icons.high_quality;
      case '480p':
        return Icons.sd;
      case '360p':
        return Icons.video_label;
      default:
        return Icons.videocam;
    }
  }
}

/// Button to show quality selector
class QualitySelectorButton extends StatelessWidget {
  final String? currentQuality;
  final bool isAdaptiveMode;
  final VoidCallback onPressed;

  const QualitySelectorButton({
    super.key,
    required this.currentQuality,
    required this.isAdaptiveMode,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          child: const Padding(
            padding: EdgeInsets.all(AppTheme.spacingS),
            child: Icon(
              Icons.settings,
              color: AppTheme.textPrimary,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}
