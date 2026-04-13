import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Neumorphic bottom navigation bar matching the JSX BotNav pattern.
///
/// Features: raised top edge, active accent indicator with glow, haptic.
class NeuBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<NeuBottomNavItem> items;

  const NeuBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.30), offset: const Offset(0, -4), blurRadius: 16),
          BoxShadow(color: Colors.white.withValues(alpha: 0.03), offset: const Offset(0, 1)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: List.generate(items.length, (i) {
              final active = i == currentIndex;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onTap(i);
                  },
                  child: _NavItem(item: items[i], active: active),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final NeuBottomNavItem item;
  final bool active;
  const _NavItem({required this.item, required this.active});

  @override
  Widget build(BuildContext context) {
    final color = active ? AppTheme.primaryColor : AppTheme.textTertiary;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Active indicator bar
        AnimatedContainer(
          duration: AppTheme.animFast,
          height: 3,
          width: active ? 20 : 0,
          margin: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor,
            borderRadius: BorderRadius.circular(2),
            boxShadow: active
                ? [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.50), blurRadius: 8)]
                : null,
          ),
        ),
        Icon(active ? item.activeIcon ?? item.icon : item.icon, size: 22, color: color),
        const SizedBox(height: 3),
        Text(
          item.label,
          style: TextStyle(fontSize: 10, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: color),
        ),
      ],
    );
  }
}

class NeuBottomNavItem {
  final IconData icon;
  final IconData? activeIcon;
  final String label;

  const NeuBottomNavItem({required this.icon, this.activeIcon, required this.label});
}

// ─── Backward compat ───
typedef SSBottomNav = NeuBottomNav;
typedef SSBottomNavBar = NeuBottomNav;
typedef SSBottomNavItem = NeuBottomNavItem;
