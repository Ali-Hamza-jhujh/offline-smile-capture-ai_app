import 'package:flutter/cupertino.dart';

import '../core/app_theme.dart';

/// Displays the glossy 3D Smile Detection Camera icon asset with optional
/// heart doodle (Home) or verified shield badge (Permission).
class SmileyCameraLogo extends StatelessWidget {
  const SmileyCameraLogo({
    super.key,
    this.size = 148,
    this.showPermissionShield = false,
    this.showHeartDoodle = false,
  });

  final double size;
  final bool showPermissionShield;
  final bool showHeartDoodle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.24,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: <Widget>[
          Image.asset(
            'assets/icon/glossy_camera_icon.png',
            width: size * 1.24,
            height: size,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
          if (showHeartDoodle)
            Positioned(
              right: -size * 0.04,
              top: -size * 0.04,
              child: Icon(
                CupertinoIcons.heart,
                color: AppTheme.electricBlue.withValues(alpha: 0.72),
                size: size * 0.20,
              ),
            ),
          if (showPermissionShield)
            Positioned(
              right: size * 0.02,
              bottom: size * 0.04,
              child: Container(
                width: size * 0.34,
                height: size * 0.34,
                decoration: BoxDecoration(
                  color: AppTheme.smileGreen,
                  shape: BoxShape.circle,
                  border: Border.all(color: CupertinoColors.white, width: 3),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: AppTheme.smileGreen.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  CupertinoIcons.checkmark_shield_fill,
                  color: CupertinoColors.white,
                  size: size * 0.19,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
