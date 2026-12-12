import 'dart:io';

import 'package:flutter/cupertino.dart';

import '../core/app_theme.dart';
import '../models/captured_photo.dart';
import '../services/app_services.dart';
import '../services/photo_storage_service.dart';
import '../widgets/glass_picker_dialog.dart';
import '../widgets/polaroid_frame_picker.dart';
import '../widgets/saved_success_dialog.dart';

/// Screen 6: Full Photo Viewer (Cupertino)
class FullPhotoViewerScreen extends StatefulWidget {
  const FullPhotoViewerScreen({
    super.key,
    required this.photo,
    this.photos,
    this.initialIndex = 0,
  });

  final CapturedPhoto photo;
  final List<CapturedPhoto>? photos;
  final int initialIndex;

  @override
  State<FullPhotoViewerScreen> createState() => _FullPhotoViewerScreenState();
}

class _FullPhotoViewerScreenState extends State<FullPhotoViewerScreen> {
  final TransformationController _transformController =
      TransformationController();
  late final PageController _pageController;
  late List<CapturedPhoto> _items;
  late int _currentIndex;
  double _zoom = 1.0;
  bool _exportingPolaroid = false;
  bool _polaroidMode = false;
  PolaroidFrameStyle _polaroidStyle = PolaroidFrameStyle.classicStudio;

  CapturedPhoto get _currentPhoto => _items[_currentIndex];

  @override
  void initState() {
    super.initState();
    _items = List<CapturedPhoto>.from(
      widget.photos != null && widget.photos!.isNotEmpty
          ? widget.photos!
          : <CapturedPhoto>[widget.photo],
    );
    _currentIndex = widget.initialIndex.clamp(0, _items.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  void _setZoom(double nextZoom) {
    final clamped = nextZoom.clamp(1.0, 4.0);
    setState(() {
      _zoom = clamped;
      _transformController.value = Matrix4.diagonal3Values(
        clamped,
        clamped,
        1.0,
      );
    });
  }

  Future<void> _toggleFavorite() async {
    final updated = await AppServicesScope.of(
      context,
    ).storage.toggleFavorite(_currentPhoto);
    if (!mounted) return;
    setState(() {
      _items[_currentIndex] = updated;
    });
  }

  void _openPolaroidTray() {
    setState(() {
      _polaroidMode = true;
      _zoom = 1.0;
      _transformController.value = Matrix4.identity();
    });
  }

  Future<void> _confirmAndSavePolaroid(PolaroidFrameStyle style) async {
    if (_exportingPolaroid) return;
    setState(() => _polaroidStyle = style);
    final confirmed = await confirmPolaroidSave(context, style);
    if (!confirmed || !mounted) return;
    setState(() => _exportingPolaroid = true);
    try {
      final str = AppServicesScope.of(context).settings.strings;
      final storage = AppServicesScope.of(context).storage;
      final ok = await storage.exportPolaroidToSystemGallery(
        _currentPhoto,
        style: style,
      );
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
      if (mounted) setState(() => _exportingPolaroid = false);
    }
  }

  Future<void> _saveToGallery() async {
    final str = AppServicesScope.of(context).settings.strings;
    final storage = AppServicesScope.of(context).storage;
    final ok = await storage.saveToSystemGallery(_currentPhoto);
    if (!mounted) return;
    await showSavedSuccessPopup(
      context,
      title: ok ? str.t('saved_gallery_title') : str.t('permission_denied'),
      message: ok
          ? str.t('saved_gallery_body')
          : str.t('permission_denied_body'),
      isError: !ok,
    );
  }

  Future<void> _confirmDelete() async {
    final str = AppServicesScope.of(context).settings.strings;
    final confirmed = await showGlassConfirmDialog(
      context: context,
      title: str.t('delete_photo_title'),
      message: str.t('delete_photo_body'),
      icon: CupertinoIcons.trash_fill,
      accentColor: AppTheme.rejectedRed,
      confirmLabel: str.t('delete'),
      cancelLabel: str.t('cancel'),
    );

    if (confirmed == true && mounted) {
      final target = _currentPhoto;
      await AppServicesScope.of(context).storage.deletePhoto(target);
      if (!mounted) return;
      if (_items.length <= 1) {
        Navigator.of(context).pop();
      } else {
        setState(() {
          _items.removeAt(_currentIndex);
          if (_currentIndex >= _items.length) {
            _currentIndex = _items.length - 1;
          }
          _zoom = 1.0;
          _transformController.value = Matrix4.identity();
        });
      }
    }
  }

  void _showMetadataSheet() {
    final str = AppServicesScope.of(context).settings.strings;
    final p = _currentPhoto;
    showGlassConfirmDialog(
      context: context,
      title: str.t('detection_details'),
      message:
          '${str.t('captured_label')}: ${p.capturedAt.toLocal()}\n'
          '${str.t('mode_label')}: ${p.autoCaptured ? str.t('auto_capture_mode') : str.t('manual_shutter')}\n'
          '${str.t('expression_label')}: ${p.topExpression.toUpperCase()}\n'
          '${str.t('happy_label')}: ${(p.happyScore * 100).toStringAsFixed(1)}% '
          '(EMA ${(p.happyEma * 100).toStringAsFixed(1)}%)\n'
          '${str.t('mouth_ratio_label')}: ${p.mouthWidthRatio.toStringAsFixed(2)}',
      icon: CupertinoIcons.info_circle_fill,
      accentColor: AppTheme.electricBlue,
      confirmLabel: str.t('close'),
      cancelLabel: null,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _transformController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServicesScope.of(context);
    final storage = services.storage;
    final str = services.settings.strings;

    return CupertinoPageScaffold(
      backgroundColor: AppTheme.cameraDark,
      child: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: CupertinoColors.white.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        CupertinoIcons.back,
                        color: CupertinoColors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  if (_items.length > 1)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: CupertinoColors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${_currentIndex + 1} / ${_items.length}  •  ${(_currentPhoto.happyScore * 100).round()}%',
                        style: const TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  GestureDetector(
                    onTap: _showMetadataSheet,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: CupertinoColors.white.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        CupertinoIcons.ellipsis,
                        color: CupertinoColors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _polaroidMode
                  ? PolaroidLivePreview(
                      photo: _currentPhoto,
                      style: _polaroidStyle,
                      onDoubleTap: () =>
                          _confirmAndSavePolaroid(_polaroidStyle),
                    )
                  : Stack(
                      alignment: Alignment.bottomCenter,
                      children: <Widget>[
                        PageView.builder(
                          controller: _pageController,
                          physics: _zoom > 1.05
                              ? const NeverScrollableScrollPhysics()
                              : const BouncingScrollPhysics(),
                          itemCount: _items.length,
                          onPageChanged: (index) {
                            setState(() {
                              _currentIndex = index;
                              _zoom = 1.0;
                              _transformController.value = Matrix4.identity();
                            });
                          },
                          itemBuilder: (_, idx) {
                            final item = _items[idx];
                            return GestureDetector(
                              onDoubleTap: () =>
                                  _setZoom(_zoom > 1.2 ? 1.0 : 2.2),
                              child: InteractiveViewer(
                                transformationController: idx == _currentIndex
                                    ? _transformController
                                    : null,
                                minScale: 1.0,
                                maxScale: 4.0,
                                onInteractionEnd: (_) {
                                  if (idx == _currentIndex) {
                                    final scale = _transformController.value
                                        .getMaxScaleOnAxis();
                                    if ((scale - _zoom).abs() > 0.05) {
                                      setState(() => _zoom = scale);
                                    }
                                  }
                                },
                                child: Center(
                                  child: Image.file(
                                    File(item.filePath),
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        Positioned(
                          bottom: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: CupertinoColors.black.withValues(
                                alpha: 0.65,
                              ),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: CupertinoColors.white.withValues(
                                  alpha: 0.24,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                CupertinoButton(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  minimumSize: Size.zero,
                                  onPressed: () => _setZoom(_zoom - 0.5),
                                  child: const Icon(
                                    CupertinoIcons.zoom_out,
                                    color: CupertinoColors.white,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                CupertinoButton(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  minimumSize: Size.zero,
                                  onPressed: () => _setZoom(_zoom + 0.5),
                                  child: const Icon(
                                    CupertinoIcons.zoom_in,
                                    color: CupertinoColors.white,
                                    size: 22,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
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
                      key: const ValueKey<String>('polaroid_tray'),
                      photo: _currentPhoto,
                      selectedStyle: _polaroidStyle,
                      saving: _exportingPolaroid,
                      onSelect: (style) =>
                          setState(() => _polaroidStyle = style),
                      onDoubleTapSave: _confirmAndSavePolaroid,
                      onSavePressed: () =>
                          _confirmAndSavePolaroid(_polaroidStyle),
                      onClose: () => setState(() => _polaroidMode = false),
                    )
                  : Container(
                      key: const ValueKey<String>('viewer_bar'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: CupertinoColors.black.withValues(alpha: 0.50),
                        border: Border(
                          top: BorderSide(
                            color: CupertinoColors.white.withValues(
                              alpha: 0.14,
                            ),
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: <Widget>[
                          _ViewerAction(
                            icon: _currentPhoto.isFavorite
                                ? CupertinoIcons.heart_fill
                                : CupertinoIcons.heart,
                            label: str.t('favorite'),
                            iconColor: _currentPhoto.isFavorite
                                ? AppTheme.rejectedRed
                                : CupertinoColors.white,
                            onTap: _toggleFavorite,
                          ),
                          _ViewerAction(
                            icon: CupertinoIcons.photo_on_rectangle,
                            label: str.t('polaroid'),
                            onTap: _openPolaroidTray,
                          ),
                          _ViewerAction(
                            icon: CupertinoIcons.share,
                            label: str.t('share'),
                            onTap: () => storage.sharePhoto(_currentPhoto),
                          ),
                          _ViewerAction(
                            icon: CupertinoIcons.trash,
                            label: str.t('delete'),
                            onTap: _confirmDelete,
                          ),
                          _ViewerAction(
                            icon: CupertinoIcons.arrow_down_to_line,
                            label: str.t('save'),
                            onTap: _saveToGallery,
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewerAction extends StatelessWidget {
  const _ViewerAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor = CupertinoColors.white,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                color: CupertinoColors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
