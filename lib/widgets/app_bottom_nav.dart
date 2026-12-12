import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../services/app_services.dart';

enum AppTab { home, gallery, settings }

/// Floating frosted-glass pill bottom navigation bar matching the Settings
/// and Gallery mockups.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentTab,
    required this.onSelect,
  });

  final AppTab currentTab;
  final ValueChanged<AppTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final settingsService = AppServicesScope.of(context).settings;

    return AnimatedBuilder(
      animation: settingsService,
      builder: (context, _) {
        final str = settingsService.settings.strings;
        final bottomPad = MediaQuery.paddingOf(context).bottom;

        return Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad + 10),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppTheme.navy.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        CupertinoColors.white.withValues(alpha: 0.86),
                        CupertinoColors.white.withValues(alpha: 0.72),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: CupertinoColors.white.withValues(alpha: 0.92),
                      width: 1.3,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      _TabItem(
                        icon: CupertinoIcons.house_fill,
                        label: str.t('tab_home'),
                        selected: currentTab == AppTab.home,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelect(AppTab.home);
                        },
                      ),
                      _TabItem(
                        icon: CupertinoIcons.photo_fill,
                        label: str.t('tab_gallery'),
                        selected: currentTab == AppTab.gallery,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelect(AppTab.gallery);
                        },
                      ),
                      _TabItem(
                        icon: CupertinoIcons.gear_solid,
                        label: str.t('tab_settings'),
                        selected: currentTab == AppTab.settings,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelect(AppTab.settings);
                        },
                      ),
                    ],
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

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppTheme.electricBlue : const Color(0xFF64748B);

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.electricBlue.withValues(alpha: 0.11)
                : CupertinoColors.transparent,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              AnimatedScale(
                scale: selected ? 1.08 : 1.0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutBack,
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
