import 'dart:ui';

import 'package:flutter/cupertino.dart';

import '../core/app_localizations.dart';
import '../models/smile_detection_result.dart';
import '../services/app_services.dart';

/// Floating live HUD pill matching Screen 3 ("Smiling!" green pill)
/// with live Happy % and hold progress bar.
class SmileStatusPill extends StatelessWidget {
  const SmileStatusPill({
    super.key,
    required this.result,
    required this.autoCaptureEnabled,
  });

  final FrameAnalysisResult? result;
  final bool autoCaptureEnabled;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppServicesScope>();
    final str =
        scope?.services.settings.strings ??
        AppStrings.forLanguage(AppLanguage.en);
    final analysis = result;
    final decision = analysis?.decision ?? SmileDecision.empty();
    final holdCount = analysis?.holdCount ?? 0;
    final requiredFrames = analysis?.requiredFrames ?? 10;
    final inCooldown = analysis?.inCooldown ?? false;
    final cooldownLeft = analysis?.cooldownRemaining ?? 0.0;

    final Color pillColor;
    final IconData icon;
    final String title;

    if (inCooldown) {
      pillColor = const Color(0xCC334155);
      icon = CupertinoIcons.hourglass;
      title = '${str.t('status_saved_wait')} ${cooldownLeft.toStringAsFixed(1)}s';
    } else if (decision.isGenuine) {
      pillColor = const Color(0xE634C759);
      icon = CupertinoIcons.smiley_fill;
      title = autoCaptureEnabled
          ? '${str.t('status_hold')} $holdCount/$requiredFrames'
          : str.t('status_smiling');
    } else if (decision.category == SmileStatusCategory.noFace) {
      pillColor = const Color(0xCC1E293B);
      icon = CupertinoIcons.viewfinder;
      title = str.t('status_look');
    } else if (decision.category == SmileStatusCategory.mouthOpen) {
      pillColor = const Color(0xE0FF3B30);
      icon = CupertinoIcons.exclamationmark_circle_fill;
      title = str.t('status_mouth_open');
    } else if (decision.category == SmileStatusCategory.notSmile) {
      pillColor = const Color(0xE0FF3B30);
      icon = CupertinoIcons.exclamationmark_circle_fill;
      title = str.t('status_not_smile');
    } else if (decision.category == SmileStatusCategory.neutral) {
      pillColor = const Color(0xD91668F3);
      icon = CupertinoIcons.smiley;
      title = str.t('status_face_locked');
    } else {
      pillColor = const Color(0xE0FF9500);
      icon = CupertinoIcons.smiley;
      title = str.t('status_not_smile');
    }

    final happyPct = (decision.happyEma * 100).clamp(0, 100).round();
    final double progress = inCooldown
        ? (1.0 - cooldownLeft / 3.0).clamp(0.0, 1.0)
        : (holdCount / requiredFrames).clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: pillColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: CupertinoColors.white.withValues(alpha: 0.20),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: CupertinoColors.black.withValues(alpha: 0.22),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(icon, color: CupertinoColors.white, size: 17),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: CupertinoColors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$happyPct%',
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (decision.isGenuine || inCooldown) ...<Widget>[
                const SizedBox(height: 6),
                SizedBox(
                  width: 190,
                  height: 4,
                  child: Stack(
                    children: <Widget>[
                      Container(
                        decoration: BoxDecoration(
                          color: CupertinoColors.white.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: progress,
                        child: Container(
                          decoration: BoxDecoration(
                            color: CupertinoColors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
