import 'dart:io';

import 'package:flutter/cupertino.dart';

import '../core/app_theme.dart';
import '../models/captured_photo.dart';
import '../services/app_services.dart';
import '../services/photo_storage_service.dart';
import '../widgets/polaroid_frame_picker.dart';
import '../widgets/saved_success_dialog.dart';
import '../widgets/wave_background.dart';

/// Screen 4: Captured Photo Preview (Cupertino)
class PhotoPreviewScreen extends StatefulWidget {
  const PhotoPreviewScreen({
    super.key,
    required this.photo,
  });

  final CapturedPhoto photo;

  @override
  State<PhotoPreviewScreen> createState() => _PhotoPreviewScreenState();
}

class _PhotoPreviewScreenState extends State<PhotoPreviewScreen> {
  bool _saving = false;
  bool _savedToGallery = false;
  bool _polaroidMode = false;
  PolaroidFrameStyle _polaroidStyle = PolaroidFrameStyle.classicStudio;

  @override
  void initState() {
    super.initState();
    _savedToGallery = widget.photo.savedToSystemGallery;
  }

  Future<void> _saveToGallery() async {
    if (_saving || _savedToGallery) return;
    setState(() => _saving = true);
    final str = AppServicesScope.of(context).settings.strings;
    try {
      final storage = AppServicesScope.of(context).storage;
      final ok = await storage.saveToSystemGallery(widget.photo);
      if (!mounted) return;
      if (ok) {
        setState(() => _savedToGallery = true);
        await showSavedSuccessPopup(context);
      } else {
        await showSavedSuccessPopup(
          context,
          title: str.t('permission_denied'),
          message: str.t('permission_denied_body'),
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      await showSavedSuccessPopup(
        context,
        title: str.t('save_failed'),
        message: '$e',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _share() async {
    await AppServicesScope.of(context).storage.sharePhoto(widget.photo);
  }

  Future<void> _confirmAndSavePolaroid(PolaroidFrameStyle style) async {
    if (_saving) return;
    setState(() => _polaroidStyle = style);
    final confirmed = await confirmPolaroidSave(context, style);
    if (!confirmed || !mounted) return;
    setState(() => _saving = true);
    final str = AppServicesScope.of(context).settings.strings;
    try {
      final ok = await AppServicesScope.of(
        context,
      ).storage.exportPolaroidToSystemGallery(widget.photo, style: style);
      if (!mounted) return;
      if (ok) {
        setState(() => _polaroidMode = false);
      }
      await showSavedSuccessPopup(
        context,
        title: ok ? str.t('polaroid_saved') : str.t('permission_denied'),
        message: ok
            ? '${str.t('polaroid_saved_body')} (${style.label})'
            : str.t('permission_denied_body'),
        isError: !ok,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final str = AppServicesScope.of(context).settings.strings;
    final photo = widget.photo;
    final happyPct = (photo.happyScore * 100).clamp(0, 100).round();
    final smileDetected = photo.isSmileDetected;

    return CupertinoPageScaffold(
      child: WaveBackground(
        cleanSurface: true,
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Icon(
                        CupertinoIcons.back,
                        color: AppTheme.navy,
                        size: 26,
                      ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () =>
                          Navigator.of(context).popUntil((r) => r.isFirst),
                      child: const Icon(
                        CupertinoIcons.house_fill,
                        color: AppTheme.electricBlue,
                        size: 25,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _polaroidMode
                    ? PolaroidLivePreview(
                        photo: photo,
                        style: _polaroidStyle,
                        onDoubleTap: () =>
                            _confirmAndSavePolaroid(_polaroidStyle),
                      )
                    : Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 26,
                          vertical: 8,
                        ),
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: AppTheme.navy.withValues(alpha: 0.14),
                                blurRadius: 24,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.file(
                            File(photo.filePath),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) => SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.25),
                    end: Offset.zero,
                  ).animate(anim),
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: _polaroidMode
                    ? PolaroidFrameTray(
                        key: const ValueKey<String>('preview_polaroid_tray'),
                        photo: photo,
                        selectedStyle: _polaroidStyle,
                        saving: _saving,
                        darkSurface: false,
                        onSelect: (style) =>
                            setState(() => _polaroidStyle = style),
                        onDoubleTapSave: _confirmAndSavePolaroid,
                        onSavePressed: () =>
                            _confirmAndSavePolaroid(_polaroidStyle),
                        onClose: () => setState(() => _polaroidMode = false),
                      )
                    : Padding(
                        key: const ValueKey<String>('preview_actions'),
                        padding: const EdgeInsets.fromLTRB(26, 12, 26, 26),
                child: Column(
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          smileDetected
                              ? CupertinoIcons.checkmark_alt_circle_fill
                              : CupertinoIcons.camera_circle_fill,
                          color: smileDetected
                              ? AppTheme.smileGreen
                              : AppTheme.electricBlue,
                          size: 25,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          smileDetected
                              ? str.t('smile_detected')
                              : str.t('photo_captured'),
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.navy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${str.t('photo_captured_sub')}  •  ${str.t('happy_label')} $happyPct%',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppTheme.navyMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          gradient: LinearGradient(
                            colors: _savedToGallery
                                ? const <Color>[
                                    AppTheme.smileGreen,
                                    Color(0xFF28A745),
                                  ]
                                : const <Color>[
                                    AppTheme.electricBlueLight,
                                    AppTheme.electricBlue,
                                  ],
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: (_savedToGallery
                                      ? AppTheme.smileGreen
                                      : AppTheme.electricBlue)
                                  .withValues(alpha: 0.28),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: CupertinoButton(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          borderRadius: BorderRadius.circular(30),
                          onPressed: _saving ? null : _saveToGallery,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Icon(
                                _savedToGallery
                                    ? CupertinoIcons.checkmark_alt
                                    : CupertinoIcons.arrow_down_to_line,
                                color: CupertinoColors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _savedToGallery
                                    ? str.t('saved_to_gallery')
                                    : (_saving
                                        ? str.t('saving')
                                        : str.t('save_to_gallery')),
                                style: const TextStyle(
                                  color: CupertinoColors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _SecondaryActionBtn(
                            icon: CupertinoIcons.refresh,
                            label: str.t('retake'),
                            onTap: () => Navigator.of(context).pop(true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SecondaryActionBtn(
                            icon: CupertinoIcons.photo_on_rectangle,
                            label: str.t('polaroid'),
                            onTap: () => setState(() => _polaroidMode = true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SecondaryActionBtn(
                            icon: CupertinoIcons.share,
                            label: str.t('share'),
                            onTap: _share,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SecondaryActionBtn extends StatelessWidget {
  const _SecondaryActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.skySurface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppTheme.skyBorder),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, color: AppTheme.navy, size: 19),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.navy,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
