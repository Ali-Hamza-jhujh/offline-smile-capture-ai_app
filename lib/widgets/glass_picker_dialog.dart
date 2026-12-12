import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';

class GlassPickerOption<T> {
  const GlassPickerOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
  });

  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
}

const Color _iosHairline = Color(0x2E3C3C43);

/// Shows an authentic iPhone-style centered frosted-glass pop-up picker
/// (`270px` wide, `14px` radius, `0.5px` hairline dividers).
Future<T?> showGlassPickerDialog<T>({
  required BuildContext context,
  required String title,
  required List<GlassPickerOption<T>> options,
  T? selectedValue,
  String cancelLabel = 'Cancel',
  IconData? headerIcon,
}) {
  HapticFeedback.selectionClick();
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: CupertinoColors.black.withValues(alpha: 0.32),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, _, _) => const SizedBox.shrink(),
    transitionBuilder: (ctx, animation, _, _) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeIn,
      );

      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 1.08, end: 1.0).animate(curved),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 276,
                maxHeight: MediaQuery.sizeOf(ctx).height * 0.72,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                  child: Container(
                    width: 276,
                    decoration: BoxDecoration(
                      color: const Color(0xEBFAFAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: CupertinoColors.white.withValues(alpha: 0.75),
                        width: 0.6,
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: CupertinoColors.black.withValues(alpha: 0.16),
                          blurRadius: 28,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 15, 16, 13),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              if (headerIcon != null) ...<Widget>[
                                Icon(
                                  headerIcon,
                                  color: AppTheme.navyMuted,
                                  size: 15,
                                ),
                                const SizedBox(width: 6),
                              ],
                              Flexible(
                                child: Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF6B7280),
                                    letterSpacing: -0.1,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(height: 0.5, color: _iosHairline),
                        Flexible(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: List<Widget>.generate(options.length, (
                                index,
                              ) {
                                final opt = options[index];
                                final isSelected =
                                    selectedValue != null &&
                                    opt.value == selectedValue;
                                return Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    CupertinoButton(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 12,
                                      ),
                                      minimumSize: const Size(
                                        double.infinity,
                                        46,
                                      ),
                                      borderRadius: BorderRadius.zero,
                                      onPressed: () {
                                        HapticFeedback.selectionClick();
                                        Navigator.of(ctx).pop(opt.value);
                                      },
                                      child: Row(
                                        children: <Widget>[
                                          const SizedBox(width: 20),
                                          Expanded(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: <Widget>[
                                                Text(
                                                  opt.label,
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    fontSize: 17,
                                                    fontWeight: isSelected
                                                        ? FontWeight.w600
                                                        : FontWeight.w400,
                                                    color:
                                                        AppTheme.electricBlue,
                                                    letterSpacing: -0.3,
                                                    decoration:
                                                        TextDecoration.none,
                                                  ),
                                                ),
                                                if (opt.subtitle != null)
                                                  Text(
                                                    opt.subtitle!,
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      color: Color(0xFF8E8E93),
                                                      fontWeight:
                                                          FontWeight.w400,
                                                      decoration:
                                                          TextDecoration.none,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          SizedBox(
                                            width: 20,
                                            child: isSelected
                                                ? const Icon(
                                                    CupertinoIcons
                                                        .checkmark_alt,
                                                    color:
                                                        AppTheme.electricBlue,
                                                    size: 19,
                                                  )
                                                : null,
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (index < options.length - 1)
                                      Container(
                                        height: 0.5,
                                        color: _iosHairline,
                                      ),
                                  ],
                                );
                              }),
                            ),
                          ),
                        ),
                        Container(height: 0.5, color: _iosHairline),
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          minimumSize: const Size(double.infinity, 46),
                          borderRadius: BorderRadius.zero,
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: Text(
                            cancelLabel,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.electricBlue,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Shows an authentic iPhone-style centered frosted-glass alert/confirm pop-up
/// (`270px` wide, `14px` radius, `0.5px` hairline action dividers).
Future<bool?> showGlassConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required IconData icon,
  Color accentColor = AppTheme.rejectedRed,
  String confirmLabel = 'Delete',
  String? cancelLabel = 'Cancel',
}) {
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: CupertinoColors.black.withValues(alpha: 0.32),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, _, _) => const SizedBox.shrink(),
    transitionBuilder: (ctx, animation, _, _) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 1.08, end: 1.0).animate(curved),
          child: Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: Container(
                  width: 276,
                  decoration: BoxDecoration(
                    color: const Color(0xEBFAFAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: CupertinoColors.white.withValues(alpha: 0.75),
                      width: 0.6,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: CupertinoColors.black.withValues(alpha: 0.16),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: CupertinoColors.black,
                                letterSpacing: -0.3,
                                decoration: TextDecoration.none,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              message,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.35,
                                color: Color(0xFF3C3C43),
                                fontWeight: FontWeight.w400,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(height: 0.5, color: _iosHairline),
                      SizedBox(
                        height: 45,
                        child: Row(
                          children: <Widget>[
                            if (cancelLabel != null) ...<Widget>[
                              Expanded(
                                child: CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  borderRadius: BorderRadius.zero,
                                  onPressed: () =>
                                      Navigator.of(ctx).pop(false),
                                  child: Text(
                                    cancelLabel,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w400,
                                      color: AppTheme.electricBlue,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ),
                              ),
                              Container(width: 0.5, color: _iosHairline),
                            ],
                            Expanded(
                              child: CupertinoButton(
                                padding: EdgeInsets.zero,
                                borderRadius: BorderRadius.zero,
                                onPressed: () => Navigator.of(ctx).pop(true),
                                child: Text(
                                  confirmLabel,
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                    color: accentColor,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
