import 'dart:io';
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../models/captured_photo.dart';
import '../services/app_services.dart';
import '../services/photo_storage_service.dart';
import 'glass_picker_dialog.dart';

enum PolaroidVisualEffect {
  none,
  glassTint,
  goldCorners,
  neonGlow,
  museumMat,
  viewfinderHud,
}

class PolaroidFrameVisual {
  const PolaroidFrameVisual({
    required this.bgTop,
    required this.bgBottom,
    required this.card,
    required this.innerBorder,
    required this.title,
    required this.date,
    required this.badge,
    this.cardBorder,
    this.effect = PolaroidVisualEffect.none,
  });

  final Color bgTop;
  final Color bgBottom;
  final Color card;
  final Color innerBorder;
  final Color title;
  final Color date;
  final Color badge;
  final Color? cardBorder;
  final PolaroidVisualEffect effect;

  static PolaroidFrameVisual of(PolaroidFrameStyle style, int happyPct) {
    switch (style) {
      case PolaroidFrameStyle.classicStudio:
        return PolaroidFrameVisual(
          bgTop: const Color(0xFFE8F0FE),
          bgBottom: const Color(0xFFD6E4FC),
          card: const Color(0xFFFFFFFF),
          innerBorder: const Color(0xFFDCE7FE),
          title: const Color(0xFF0E1B3A),
          date: const Color(0xFF475569),
          badge: happyPct >= 50
              ? const Color(0xFF34C759)
              : const Color(0xFF1668F3),
        );
      case PolaroidFrameStyle.appleGlass:
        return const PolaroidFrameVisual(
          bgTop: Color(0xFF1668F3),
          bgBottom: Color(0xFF5E5CE6),
          card: Color(0xEBEEF5FF),
          cardBorder: Color(0xFFFFFFFF),
          innerBorder: Color(0xFFBFDBFE),
          title: Color(0xFF0F172A),
          date: Color(0xFF334155),
          badge: Color(0xFF007AFF),
          effect: PolaroidVisualEffect.glassTint,
        );
      case PolaroidFrameStyle.kodakFilm:
        return const PolaroidFrameVisual(
          bgTop: Color(0xFF121216),
          bgBottom: Color(0xFF1E1E24),
          card: Color(0xFF1C1C20),
          cardBorder: Color(0xFF484850),
          innerBorder: Color(0xFFF59E0B),
          title: Color(0xFFFAFAFA),
          date: Color(0xFFA1A1AA),
          badge: Color(0xFFD97706),
        );
      case PolaroidFrameStyle.washiScrapbook:
        return const PolaroidFrameVisual(
          bgTop: Color(0xFFF4EEE5),
          bgBottom: Color(0xFFE8DFD2),
          card: Color(0xFFFFFDF9),
          cardBorder: Color(0xFFE0D6C6),
          innerBorder: Color(0xFFC6B298),
          title: Color(0xFF443126),
          date: Color(0xFF786052),
          badge: Color(0xFFB47048),
        );
      case PolaroidFrameStyle.midnightGold:
        return const PolaroidFrameVisual(
          bgTop: Color(0xFF0B1120),
          bgBottom: Color(0xFF18142A),
          card: Color(0xFF141A2C),
          cardBorder: Color(0xFFD4AF37),
          innerBorder: Color(0xFFEAB308),
          title: Color(0xFFFAF0CA),
          date: Color(0xFFCBD5E1),
          badge: Color(0xFFD4AF37),
          effect: PolaroidVisualEffect.goldCorners,
        );
      case PolaroidFrameStyle.neonCyber:
        return const PolaroidFrameVisual(
          bgTop: Color(0xFF0A081C),
          bgBottom: Color(0xFF1C0A30),
          card: Color(0xFF0F172A),
          cardBorder: Color(0xFF22D3EE),
          innerBorder: Color(0xFFE879F9),
          title: Color(0xFF67E8F9),
          date: Color(0xFFF0ABFC),
          badge: Color(0xFFD946EF),
          effect: PolaroidVisualEffect.neonGlow,
        );
      case PolaroidFrameStyle.sunsetAura:
        return const PolaroidFrameVisual(
          bgTop: Color(0xFFFDBA74),
          bgBottom: Color(0xFFF472B6),
          card: Color(0xFFFFFAF7),
          cardBorder: Color(0xFFFED7AA),
          innerBorder: Color(0xFFFB923C),
          title: Color(0xFF7C2D12),
          date: Color(0xFF9D174D),
          badge: Color(0xFFF97316),
        );
      case PolaroidFrameStyle.galleryMat:
        return const PolaroidFrameVisual(
          bgTop: Color(0xFFE2E8F0),
          bgBottom: Color(0xFFCBD5E1),
          card: Color(0xFFFAFAF9),
          cardBorder: Color(0xFF94A3B8),
          innerBorder: Color(0xFF64748B),
          title: Color(0xFF0F172A),
          date: Color(0xFF64748B),
          badge: Color(0xFF1E293B),
          effect: PolaroidVisualEffect.museumMat,
        );
      case PolaroidFrameStyle.viewfinderPro:
        return const PolaroidFrameVisual(
          bgTop: Color(0xFF111827),
          bgBottom: Color(0xFF030712),
          card: Color(0xFF1C222E),
          cardBorder: Color(0xFF4B5563),
          innerBorder: Color(0xFFFACC15),
          title: Color(0xFFF9FAFB),
          date: Color(0xFFFACC15),
          badge: Color(0xFF16A34A),
          effect: PolaroidVisualEffect.viewfinderHud,
        );
      case PolaroidFrameStyle.sakuraBlush:
        return const PolaroidFrameVisual(
          bgTop: Color(0xFFFDE0EF),
          bgBottom: Color(0xFFE9D5FF),
          card: Color(0xFFFFF9FC),
          cardBorder: Color(0xFFF472B6),
          innerBorder: Color(0xFFF9A8D4),
          title: Color(0xFF831843),
          date: Color(0xFF6B21A8),
          badge: Color(0xFFEC4899),
        );
      case PolaroidFrameStyle.retroSepia:
        return const PolaroidFrameVisual(
          bgTop: Color(0xFFECE0CE),
          bgBottom: Color(0xFFDAC8B0),
          card: Color(0xFFFDF9F0),
          cardBorder: Color(0xFFD4C2A8),
          innerBorder: Color(0xFFB4783E),
          title: Color(0xFF45220E),
          date: Color(0xFF784A2A),
          badge: Color(0xFFB45309),
        );
      case PolaroidFrameStyle.emeraldBotanic:
        return const PolaroidFrameVisual(
          bgTop: Color(0xFF14532D),
          bgBottom: Color(0xFF064E3B),
          card: Color(0xFFF7FAF7),
          cardBorder: Color(0xFF34D399),
          innerBorder: Color(0xFF10B981),
          title: Color(0xFF064E3B),
          date: Color(0xFF047857),
          badge: Color(0xFF059669),
        );
    }
  }
}

/// Live interactive Polaroid frame preview rendered directly on the viewer
/// canvas as the user taps different frame styles in the tray below.
class PolaroidLivePreview extends StatelessWidget {
  const PolaroidLivePreview({
    super.key,
    required this.photo,
    required this.style,
    this.onDoubleTap,
  });

  final CapturedPhoto photo;
  final PolaroidFrameStyle style;
  final VoidCallback? onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final pct = (photo.happyScore * 100).round().clamp(0, 100);
    final visual = PolaroidFrameVisual.of(style, pct);
    final dateText =
        '${photo.capturedAt.year}-${photo.capturedAt.month.toString().padLeft(2, '0')}-${photo.capturedAt.day.toString().padLeft(2, '0')}';

    final String subtitleText =
        visual.effect == PolaroidVisualEffect.viewfinderHud
        ? 'ISO 100 • f/1.8 • $dateText'
        : dateText;

    return GestureDetector(
      onDoubleTap: onDoubleTap,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[visual.bgTop, visual.bgBottom],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: visual.effect == PolaroidVisualEffect.neonGlow
                      ? visual.innerBorder.withValues(alpha: 0.42)
                      : CupertinoColors.black.withValues(alpha: 0.24),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
              decoration: BoxDecoration(
                color: visual.card,
                borderRadius: BorderRadius.circular(
                  visual.effect == PolaroidVisualEffect.glassTint ? 14 : 6,
                ),
                border: visual.cardBorder != null
                    ? Border.all(
                        color: visual.cardBorder!,
                        width: visual.effect == PolaroidVisualEffect.neonGlow
                            ? 2.2
                            : 1.6,
                      )
                    : null,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: visual.effect == PolaroidVisualEffect.neonGlow
                        ? visual.cardBorder!.withValues(alpha: 0.45)
                        : CupertinoColors.black.withValues(alpha: 0.16),
                    blurRadius: 16,
                    offset: const Offset(3, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Flexible(
                    child: Stack(
                      children: <Widget>[
                        Container(
                          padding: visual.effect ==
                                  PolaroidVisualEffect.museumMat
                              ? const EdgeInsets.all(6)
                              : EdgeInsets.zero,
                          decoration: BoxDecoration(
                            color: visual.effect ==
                                    PolaroidVisualEffect.museumMat
                                ? const Color(0xFFE2E8F0)
                                : null,
                            border: Border.all(
                              color: visual.innerBorder,
                              width: 1.6,
                            ),
                          ),
                          child: Image.file(
                            File(photo.filePath),
                            fit: BoxFit.contain,
                          ),
                        ),
                        if (visual.effect ==
                                PolaroidVisualEffect.goldCorners ||
                            visual.effect ==
                                PolaroidVisualEffect.viewfinderHud)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _CornerBracketsPainter(
                                  color: visual.innerBorder,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              'SmileSnap AI',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: visual.title,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitleText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: visual.date,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: visual.badge,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '$pct% HAPPY',
                          style: const TextStyle(
                            color: CupertinoColors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CornerBracketsPainter extends CustomPainter {
  const _CornerBracketsPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;
    const pad = 6.0;
    const len = 18.0;

    // Top-left
    canvas.drawLine(const Offset(pad, pad), const Offset(pad + len, pad), paint);
    canvas.drawLine(const Offset(pad, pad), const Offset(pad, pad + len), paint);
    // Top-right
    canvas.drawLine(
      Offset(size.width - pad - len, pad),
      Offset(size.width - pad, pad),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - pad, pad),
      Offset(size.width - pad, pad + len),
      paint,
    );
    // Bottom-left
    canvas.drawLine(
      Offset(pad, size.height - pad - len),
      Offset(pad, size.height - pad),
      paint,
    );
    canvas.drawLine(
      Offset(pad, size.height - pad),
      Offset(pad + len, size.height - pad),
      paint,
    );
    // Bottom-right
    canvas.drawLine(
      Offset(size.width - pad - len, size.height - pad),
      Offset(size.width - pad, size.height - pad),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - pad, size.height - pad - len),
      Offset(size.width - pad, size.height - pad),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerBracketsPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Bottom frosted-glass iPhone-style Polaroid frame carousel that slides up
/// from below. Single-tap previews live; double-tap triggers Yes/No save.
class PolaroidFrameTray extends StatelessWidget {
  const PolaroidFrameTray({
    super.key,
    required this.photo,
    required this.selectedStyle,
    required this.onSelect,
    required this.onDoubleTapSave,
    required this.onSavePressed,
    required this.onClose,
    this.saving = false,
    this.darkSurface = true,
  });

  final CapturedPhoto photo;
  final PolaroidFrameStyle selectedStyle;
  final ValueChanged<PolaroidFrameStyle> onSelect;
  final ValueChanged<PolaroidFrameStyle> onDoubleTapSave;
  final VoidCallback onSavePressed;
  final VoidCallback onClose;
  final bool saving;
  final bool darkSurface;

  @override
  Widget build(BuildContext context) {
    final str = AppServicesScope.of(context).settings.strings;
    final pct = (photo.happyScore * 100).round().clamp(0, 100);
    final fgColor = darkSurface ? CupertinoColors.white : AppTheme.navy;
    final subColor = darkSurface
        ? CupertinoColors.white.withValues(alpha: 0.68)
        : AppTheme.navyMuted;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
          decoration: BoxDecoration(
            color: darkSurface
                ? const Color(0xD10B1120)
                : const Color(0xEBFFFFFF),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(28),
            ),
            border: Border(
              top: BorderSide(
                color: darkSurface
                    ? CupertinoColors.white.withValues(alpha: 0.16)
                    : AppTheme.skyBorder,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: fgColor.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Row(
                children: <Widget>[
                  GestureDetector(
                    onTap: saving ? null : onClose,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: fgColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        CupertinoIcons.xmark,
                        color: fgColor,
                        size: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${PolaroidFrameStyle.values.length} ${str.t('polaroid_frames')}',
                          style: TextStyle(
                            color: fgColor,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          str.t('polaroid_hint'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: subColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 7,
                    ),
                    minimumSize: Size.zero,
                    color: AppTheme.electricBlue,
                    borderRadius: BorderRadius.circular(18),
                    onPressed: saving ? null : onSavePressed,
                    child: saving
                        ? const CupertinoActivityIndicator(
                            radius: 8,
                            color: CupertinoColors.white,
                          )
                        : Text(
                            str.t('save'),
                            style: const TextStyle(
                              color: CupertinoColors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 108,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: PolaroidFrameStyle.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, index) {
                    final style = PolaroidFrameStyle.values[index];
                    final visual = PolaroidFrameVisual.of(style, pct);
                    final isSelected = style == selectedStyle;

                    return GestureDetector(
                      onTap: saving
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              onSelect(style);
                            },
                      onDoubleTap: saving
                          ? null
                          : () {
                              HapticFeedback.mediumImpact();
                              onDoubleTapSave(style);
                            },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 74,
                            height: 82,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: <Color>[visual.bgTop, visual.bgBottom],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? AppTheme.electricBlue
                                    : fgColor.withValues(alpha: 0.16),
                                width: isSelected ? 2.5 : 1,
                              ),
                              boxShadow: isSelected
                                  ? <BoxShadow>[
                                      BoxShadow(
                                        color: AppTheme.electricBlue.withValues(
                                          alpha: 0.4,
                                        ),
                                        blurRadius: 10,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
                              decoration: BoxDecoration(
                                color: visual.card,
                                borderRadius: BorderRadius.circular(4),
                                border: visual.cardBorder != null
                                    ? Border.all(
                                        color: visual.cardBorder!,
                                        width: 1,
                                      )
                                    : null,
                              ),
                              child: Column(
                                children: <Widget>[
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(2),
                                      child: Image.file(
                                        File(photo.filePath),
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        cacheWidth: 120,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: <Widget>[
                                      Container(
                                        width: 22,
                                        height: 3,
                                        decoration: BoxDecoration(
                                          color: visual.title.withValues(
                                            alpha: 0.75,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(2),
                                        ),
                                      ),
                                      Container(
                                        width: 10,
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: visual.badge,
                                          borderRadius:
                                              BorderRadius.circular(2),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            style.label,
                            style: TextStyle(
                              color: isSelected
                                  ? (darkSurface
                                        ? CupertinoColors.white
                                        : AppTheme.electricBlue)
                                  : subColor,
                              fontSize: 11,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks the user Yes/No to save the photo with the selected Polaroid frame.
Future<bool> confirmPolaroidSave(
  BuildContext context,
  PolaroidFrameStyle style,
) async {
  final str = AppServicesScope.of(context).settings.strings;
  final confirmed = await showGlassConfirmDialog(
    context: context,
    title: str.t('save_polaroid_title'),
    message: '${str.t('save_polaroid_body')} (${style.label})',
    icon: CupertinoIcons.photo_on_rectangle,
    accentColor: AppTheme.electricBlue,
    confirmLabel: str.t('yes'),
    cancelLabel: str.t('no'),
  );
  return confirmed == true;
}
