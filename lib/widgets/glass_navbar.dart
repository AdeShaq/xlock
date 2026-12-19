import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';

class GlassNavBar extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTabSelected;
  final VoidCallback onTripleTapHome;
  final AppRepository? repository;

  const GlassNavBar({
    Key? key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onTripleTapHome,
    this.repository,
  }) : super(key: key);

  @override
  State<GlassNavBar> createState() => _GlassNavBarState();
}

class _GlassNavBarState extends State<GlassNavBar> {
  int _homeTapCount = 0;
  DateTime? _lastHomeTapTime;

  void _handleHomeTap() {
    final now = DateTime.now();
    if (_lastHomeTapTime != null && now.difference(_lastHomeTapTime!) < const Duration(milliseconds: 700)) {
      _homeTapCount++;
    } else {
      _homeTapCount = 1;
    }
    _lastHomeTapTime = now;

    if (_homeTapCount >= 3) {
      _homeTapCount = 0;
      widget.onTripleTapHome();
    } else {
      widget.onTabSelected(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repository;

    final activeTabDefs = <_NavItemData>[
      _NavItemData(
        icon: Icons.shield_outlined,
        activeIcon: Icons.shield,
        label: 'Home',
        onTapOverride: _handleHomeTap,
      ),
    ];

    if (repo == null || repo.isPillarEnabled('focus')) {
      activeTabDefs.add(_NavItemData(
        icon: Icons.center_focus_strong_outlined,
        activeIcon: Icons.center_focus_strong,
        label: 'Focus',
      ));
    }
    if (repo == null || repo.isPillarEnabled('faith')) {
      activeTabDefs.add(_NavItemData(
        icon: Icons.church_outlined,
        activeIcon: Icons.church,
        label: 'Faith',
      ));
    }
    if (repo == null || repo.isPillarEnabled('body')) {
      activeTabDefs.add(_NavItemData(
        icon: Icons.fitness_center_outlined,
        activeIcon: Icons.fitness_center,
        label: 'Body',
      ));
    }
    if (repo == null || repo.isPillarEnabled('recovery')) {
      activeTabDefs.add(_NavItemData(
        icon: Icons.health_and_safety_outlined,
        activeIcon: Icons.health_and_safety,
        label: 'Recover',
      ));
    }

    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      margin: EdgeInsets.only(left: 16, right: 16, bottom: bottomInset + 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.7),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: Colors.white.withOpacity(0.04),
            blurRadius: 16,
            spreadRadius: -2,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF141416).withOpacity(0.85),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: Colors.white.withOpacity(0.14),
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: activeTabDefs.asMap().entries.map((e) {
                final idx = e.key;
                final item = e.value;
                return _buildNavItem(
                  index: idx,
                  icon: item.icon,
                  activeIcon: item.activeIcon,
                  label: item.label,
                  onTapOverride: item.onTapOverride,
                );
              }).toList(),
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.25, end: 0, curve: Curves.easeOutBack);
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    VoidCallback? onTapOverride,
  }) {
    final isSelected = widget.currentIndex == index;

    return GestureDetector(
      onTap: () {
        if (onTapOverride != null) {
          onTapOverride();
        } else {
          widget.onTabSelected(index);
        }
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: isSelected ? 16 : 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              color: isSelected ? Colors.black : const Color(0xFF8E8E93),
              size: isSelected ? 22 : 21,
            ).animate(target: isSelected ? 1 : 0).scaleXY(end: 1.05, duration: 180.ms),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTypography.mono(
                  size: 12,
                  weight: FontWeight.w700,
                  color: Colors.black,
                ),
              ).animate().fadeIn(duration: 180.ms).slideX(begin: 0.1, end: 0),
            ],
          ],
        ),
      ),
    );
  }
}

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final VoidCallback? onTapOverride;

  _NavItemData({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.onTapOverride,
  });
}
