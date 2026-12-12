import 'dart:io';
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/app_localizations.dart';
import '../core/app_theme.dart';
import '../models/captured_photo.dart';
import '../services/app_services.dart';
import '../services/photo_storage_service.dart';
import '../widgets/glass_picker_dialog.dart';
import '../widgets/saved_success_dialog.dart';
import '../widgets/wave_background.dart';
import 'full_photo_viewer_screen.dart';

/// Screen 5: My Gallery Screen (Cupertino)
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({
    super.key,
    this.showBackButton = false,
    this.onStartCamera,
  });

  final bool showBackButton;
  final VoidCallback? onStartCamera;

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  GalleryFilter _filter = GalleryFilter.all;
  GallerySort _sort = GallerySort.newest;
  int _crossAxisCount = 3;
  bool _selectionMode = false;
  final Set<String> _selectedIds = <String>{};
  bool _unlocked = false;
  String _pinEntry = '';
  bool _pinError = false;
  bool _creatingCollage = false;

  Future<void> _createCollage(
    PhotoStorageService storage,
    List<CapturedPhoto> visibleItems,
  ) async {
    if (_creatingCollage) return;
    final selected = visibleItems
        .where((p) => _selectedIds.contains(p.id))
        .take(4)
        .toList(growable: false);
    if (selected.length < 2) return;

    setState(() => _creatingCollage = true);
    try {
      final collage = await storage.createCollage(selected);
      if (!mounted) return;
      _exitSelectionMode();
      if (collage != null) {
        await Navigator.of(context, rootNavigator: true).push(
          CupertinoPageRoute<void>(
            builder: (_) => FullPhotoViewerScreen(photo: collage),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _creatingCollage = false);
    }
  }

  void _onPinDigit(String digit, String expectedPin) {
    HapticFeedback.selectionClick();
    if (_pinEntry.length >= 4) return;
    setState(() {
      _pinError = false;
      _pinEntry += digit;
    });
    if (_pinEntry.length == 4) {
      if (_pinEntry == expectedPin) {
        HapticFeedback.mediumImpact();
        setState(() {
          _unlocked = true;
          _pinEntry = '';
          _pinError = false;
        });
      } else {
        HapticFeedback.heavyImpact();
        Future<void>.delayed(const Duration(milliseconds: 280), () {
          if (mounted) {
            setState(() {
              _pinEntry = '';
              _pinError = true;
            });
          }
        });
      }
    }
  }

  String _filterLabel(AppStrings str, GalleryFilter f) {
    switch (f) {
      case GalleryFilter.all:
        return str.t('filter_all');
      case GalleryFilter.favorites:
        return str.t('filter_favorites');
      case GalleryFilter.today:
        return str.t('filter_today');
      case GalleryFilter.thisWeek:
        return str.t('filter_week');
      case GalleryFilter.thisMonth:
        return str.t('filter_month');
    }
  }

  String _sortLabel(AppStrings str, GallerySort s) {
    switch (s) {
      case GallerySort.newest:
        return str.t('sort_newest');
      case GallerySort.highestSmile:
        return str.t('sort_top');
      case GallerySort.autoOnly:
        return str.t('sort_auto');
    }
  }

  Future<void> _pickSort(BuildContext context, AppStrings str) async {
    final chosen = await showGlassPickerDialog<GallerySort>(
      context: context,
      title: str.t('sort_filter'),
      headerIcon: CupertinoIcons.arrow_up_arrow_down,
      selectedValue: _sort,
      cancelLabel: str.t('cancel'),
      options: GallerySort.values
          .map(
            (s) => GlassPickerOption<GallerySort>(
              value: s,
              label: _sortLabel(str, s),
            ),
          )
          .toList(),
    );
    if (chosen != null) {
      setState(() => _sort = chosen);
    }
  }

  Future<void> _saveSelected(
    PhotoStorageService storage,
    List<CapturedPhoto> visibleItems,
  ) async {
    final selected = visibleItems
        .where((p) => _selectedIds.contains(p.id))
        .toList(growable: false);
    if (selected.isEmpty) return;

    final savedCount = await storage.saveMultipleToSystemGallery(selected);
    if (savedCount > 0 && mounted) {
      await AppServicesScope.of(context).notifications.notifySavedToGallery(
        savedCount,
      );
    }
    if (!mounted) return;
    final str = AppServicesScope.of(context).settings.strings;
    await showSavedSuccessPopup(
      context,
      title: savedCount > 0
          ? str.t('saved_gallery_title')
          : str.t('permission_denied'),
      message: savedCount > 0
          ? '${str.t('saved_gallery_body')} ($savedCount)'
          : str.t('permission_denied_body'),
      isError: savedCount == 0,
    );
    if (savedCount > 0 && mounted) {
      _exitSelectionMode();
    }
  }

  Future<void> _shareSelected(
    PhotoStorageService storage,
    List<CapturedPhoto> visibleItems,
  ) async {
    final selected = visibleItems
        .where((p) => _selectedIds.contains(p.id))
        .toList(growable: false);
    if (selected.isEmpty) return;
    await storage.sharePhotos(selected);
  }

  void _enterSelectionMode([String? initialPhotoId]) {
    HapticFeedback.mediumImpact();
    setState(() {
      _selectionMode = true;
      if (initialPhotoId != null) {
        _selectedIds.add(initialPhotoId);
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelection(String photoId) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedIds.contains(photoId)) {
        _selectedIds.remove(photoId);
      } else {
        _selectedIds.add(photoId);
      }
    });
  }

  void _toggleSelectAll(List<CapturedPhoto> visibleItems) {
    HapticFeedback.selectionClick();
    final visibleIds = visibleItems.map((p) => p.id).toSet();
    final allSelected =
        visibleIds.isNotEmpty && visibleIds.every(_selectedIds.contains);
    setState(() {
      if (allSelected) {
        _selectedIds.removeAll(visibleIds);
      } else {
        _selectedIds.addAll(visibleIds);
      }
    });
  }

  Future<void> _confirmDeleteSelected(
    PhotoStorageService storage,
    List<CapturedPhoto> visibleItems,
  ) async {
    final toDelete = visibleItems
        .where((p) => _selectedIds.contains(p.id))
        .toList(growable: false);
    if (toDelete.isEmpty) return;

    final count = toDelete.length;
    final str = AppServicesScope.of(context).settings.strings;
    final confirmed = await showGlassConfirmDialog(
      context: context,
      title: '${str.t('delete_photo_title')} ($count)',
      message: count == 1
          ? str.t('delete_single_gallery')
          : str.t('delete_multi_gallery'),
      icon: CupertinoIcons.trash_fill,
      accentColor: AppTheme.rejectedRed,
      confirmLabel: str.t('delete'),
      cancelLabel: str.t('cancel'),
    );

    if (confirmed == true) {
      await storage.deletePhotos(toDelete);
      if (!mounted) return;
      _exitSelectionMode();
    }
  }

  String _formatDate(DateTime dt) {
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${months[dt.month - 1]} ${dt.day}, $h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServicesScope.of(context);
    final storage = services.storage;
    final settingsService = services.settings;

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[settingsService, storage]),
      builder: (context, _) {
        final str = settingsService.settings.strings;
        final isLocked = settingsService.settings.isGalleryLocked;
        if (isLocked && !_unlocked) {
          return CupertinoPageScaffold(
            child: WaveBackground(
              cleanSurface: true,
              child: SafeArea(
                child: _buildPinLockView(
                  str: str,
                  expectedPin: settingsService.settings.galleryPin!,
                ),
              ),
            ),
          );
        }
        final items = storage.filterAndSort(_filter, _sort);
        final selectedVisibleCount = items
            .where((p) => _selectedIds.contains(p.id))
            .length;
        final allVisibleSelected =
            items.isNotEmpty && selectedVisibleCount == items.length;

        return CupertinoPageScaffold(
          child: WaveBackground(
            cleanSurface: true,
            child: SafeArea(
              child: Stack(
                children: <Widget>[
                  Column(
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                        child: Row(
                          children: <Widget>[
                            if (_selectionMode)
                              CupertinoButton(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                minimumSize: Size.zero,
                                onPressed: _exitSelectionMode,
                                child: Text(
                                  str.t('cancel'),
                                  style: const TextStyle(
                                    color: AppTheme.electricBlue,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              )
                            else if (widget.showBackButton)
                              CupertinoButton(
                                padding: const EdgeInsets.only(right: 8),
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Icon(
                                  CupertinoIcons.back,
                                  color: AppTheme.navy,
                                  size: 26,
                                ),
                              ),
                            Expanded(
                              child: Text(
                                _selectionMode
                                    ? (selectedVisibleCount == 0
                                          ? 'Select Photos'
                                          : '$selectedVisibleCount Selected')
                                    : str.t('my_gallery'),
                                textAlign: _selectionMode
                                    ? TextAlign.center
                                    : TextAlign.start,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.navy,
                                  letterSpacing: -0.4,
                                ),
                              ),
                            ),
                            if (_selectionMode)
                              CupertinoButton(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                minimumSize: Size.zero,
                                onPressed: items.isEmpty
                                    ? null
                                    : () => _toggleSelectAll(items),
                                child: Text(
                                  allVisibleSelected
                                      ? str.t('deselect_all')
                                      : str.t('select_all'),
                                  style: const TextStyle(
                                    color: AppTheme.electricBlue,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              )
                            else ...<Widget>[
                              if (items.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: CupertinoButton(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    color: AppTheme.skySurface,
                                    borderRadius: BorderRadius.circular(16),
                                    onPressed: () => _enterSelectionMode(),
                                    child: Text(
                                      str.t('select'),
                                      style: const TextStyle(
                                        color: AppTheme.electricBlue,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                onPressed: () {
                                  setState(() {
                                    _crossAxisCount =
                                        _crossAxisCount == 3 ? 2 : 3;
                                  });
                                },
                                child: Icon(
                                  _crossAxisCount == 3
                                      ? CupertinoIcons.square_grid_2x2_fill
                                      : CupertinoIcons.square_grid_3x2_fill,
                                  color: AppTheme.electricBlue,
                                  size: 24,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 38,
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          children: <Widget>[
                            GestureDetector(
                              onTap: () => _pickSort(context, str),
                              child: Container(
                                alignment: Alignment.center,
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: _sort != GallerySort.newest
                                      ? AppTheme.electricBlue.withValues(
                                          alpha: 0.14,
                                        )
                                      : CupertinoColors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: _sort != GallerySort.newest
                                        ? AppTheme.electricBlue
                                        : AppTheme.skyBorder,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    const Icon(
                                      CupertinoIcons.arrow_up_arrow_down,
                                      size: 13,
                                      color: AppTheme.electricBlue,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      _sortLabel(str, _sort),
                                      style: const TextStyle(
                                        color: AppTheme.electricBlue,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            ...GalleryFilter.values.map((f) {
                              final selected = _filter == f;
                              return GestureDetector(
                                onTap: () => setState(() => _filter = f),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  alignment: Alignment.center,
                                  margin: const EdgeInsets.only(right: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppTheme.electricBlue
                                        : CupertinoColors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: selected
                                          ? AppTheme.electricBlue
                                          : AppTheme.skyBorder,
                                    ),
                                  ),
                                  child: Text(
                                    _filterLabel(str, f),
                                    style: TextStyle(
                                      color: selected
                                          ? CupertinoColors.white
                                          : AppTheme.navy,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: items.isEmpty
                            ? _buildEmptyState(str)
                            : GridView.builder(
                                padding: EdgeInsets.fromLTRB(
                                  16,
                                  2,
                                  16,
                                  _selectionMode ? 168 : 100,
                                ),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: _crossAxisCount,
                                      crossAxisSpacing: 10,
                                      mainAxisSpacing: 10,
                                      childAspectRatio: 0.92,
                                    ),
                                itemCount: items.length,
                                itemBuilder: (context, idx) {
                                  final photo = items[idx];
                                  final isSelected = _selectedIds.contains(
                                    photo.id,
                                  );
                                  return _GalleryTile(
                                    photo: photo,
                                    dateLabel: _formatDate(photo.capturedAt),
                                    selectionMode: _selectionMode,
                                    selected: isSelected,
                                    onLongPress: () =>
                                        _enterSelectionMode(photo.id),
                                    onTap: () {
                                      if (_selectionMode) {
                                        _toggleSelection(photo.id);
                                      } else {
                                        Navigator.of(
                                          context,
                                          rootNavigator: true,
                                        ).push(
                                          CupertinoPageRoute<void>(
                                            builder: (_) =>
                                                FullPhotoViewerScreen(
                                                  photo: photo,
                                                  photos: items,
                                                  initialIndex: idx,
                                                ),
                                          ),
                                        );
                                      }
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                  if (_selectionMode)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: widget.showBackButton ? 16 : 92,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: CupertinoColors.white.withValues(
                                alpha: 0.92,
                              ),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: AppTheme.skyBorder),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: AppTheme.navy.withValues(alpha: 0.14),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                if (selectedVisibleCount >= 2 &&
                                    selectedVisibleCount <= 4) ...<Widget>[
                                  SizedBox(
                                    width: double.infinity,
                                    child: CupertinoButton(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 9,
                                      ),
                                      minimumSize: Size.zero,
                                      color: AppTheme.smileGreen,
                                      borderRadius: BorderRadius.circular(14),
                                      onPressed: _creatingCollage
                                          ? null
                                          : () =>
                                                _createCollage(storage, items),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: <Widget>[
                                          const Icon(
                                            CupertinoIcons
                                                .rectangle_grid_2x2_fill,
                                            color: CupertinoColors.white,
                                            size: 16,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            _creatingCollage
                                                ? 'Creating Collage...'
                                                : 'Create Collage ($selectedVisibleCount)',
                                            style: const TextStyle(
                                              color: CupertinoColors.white,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                Row(
                              children: <Widget>[
                                Expanded(
                                  flex: 3,
                                  child: CupertinoButton(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 10,
                                    ),
                                    minimumSize: Size.zero,
                                    color: selectedVisibleCount > 0
                                        ? AppTheme.electricBlue
                                        : AppTheme.electricBlue.withValues(
                                            alpha: 0.35,
                                          ),
                                    borderRadius: BorderRadius.circular(14),
                                    onPressed: selectedVisibleCount > 0
                                        ? () => _saveSelected(storage, items)
                                        : null,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: <Widget>[
                                          const Icon(
                                            CupertinoIcons.arrow_down_to_line,
                                            color: CupertinoColors.white,
                                            size: 15,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            str.t('save'),
                                            style: const TextStyle(
                                              color: CupertinoColors.white,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 3,
                                  child: CupertinoButton(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 10,
                                    ),
                                    minimumSize: Size.zero,
                                    color: selectedVisibleCount > 0
                                        ? AppTheme.skySurface
                                        : AppTheme.skySurface.withValues(
                                            alpha: 0.5,
                                          ),
                                    borderRadius: BorderRadius.circular(14),
                                    onPressed: selectedVisibleCount > 0
                                        ? () => _shareSelected(storage, items)
                                        : null,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: <Widget>[
                                          Icon(
                                            CupertinoIcons.share,
                                            color: selectedVisibleCount > 0
                                                ? AppTheme.electricBlue
                                                : AppTheme.navyMuted,
                                            size: 15,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            str.t('share'),
                                            style: TextStyle(
                                              color: selectedVisibleCount > 0
                                                  ? AppTheme.electricBlue
                                                  : AppTheme.navyMuted,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 4,
                                  child: CupertinoButton(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 10,
                                    ),
                                    minimumSize: Size.zero,
                                    color: selectedVisibleCount > 0
                                        ? AppTheme.rejectedRed
                                        : AppTheme.rejectedRed.withValues(
                                            alpha: 0.35,
                                          ),
                                    borderRadius: BorderRadius.circular(14),
                                    onPressed: selectedVisibleCount > 0
                                        ? () => _confirmDeleteSelected(
                                            storage,
                                            items,
                                          )
                                        : null,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: <Widget>[
                                          const Icon(
                                            CupertinoIcons.trash_fill,
                                            color: CupertinoColors.white,
                                            size: 15,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            selectedVisibleCount > 0
                                                ? '${str.t('delete')} ($selectedVisibleCount)'
                                                : str.t('delete'),
                                            style: const TextStyle(
                                              color: CupertinoColors.white,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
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
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPinLockView({
    required AppStrings str,
    required String expectedPin,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 12, 28, 96),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: AppTheme.electricBlue.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                CupertinoIcons.lock_fill,
                color: AppTheme.electricBlue,
                size: 28,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              str.t('gallery_locked'),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _pinError
                  ? 'Incorrect passcode. Try again.'
                  : str.t('enter_pin'),
              style: TextStyle(
                fontSize: 13.5,
                color: _pinError ? AppTheme.rejectedRed : AppTheme.navyMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List<Widget>.generate(4, (i) {
                final filled = i < _pinEntry.length;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled
                        ? (_pinError
                              ? AppTheme.rejectedRed
                              : AppTheme.electricBlue)
                        : CupertinoColors.transparent,
                    border: Border.all(
                      color: _pinError
                          ? AppTheme.rejectedRed
                          : AppTheme.electricBlue,
                      width: 1.8,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: 246,
              child: Wrap(
                spacing: 18,
                runSpacing: 14,
                alignment: WrapAlignment.center,
                children: <Widget>[
                  for (final d in const <String>[
                    '1', '2', '3', '4', '5', '6', '7', '8', '9',
                  ])
                    _PinKeyButton(
                      label: d,
                      onTap: () => _onPinDigit(d, expectedPin),
                    ),
                  const SizedBox(width: 68, height: 56),
                  _PinKeyButton(
                    label: '0',
                    onTap: () => _onPinDigit('0', expectedPin),
                  ),
                  GestureDetector(
                    onTap: () {
                      if (_pinEntry.isNotEmpty) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _pinEntry = _pinEntry.substring(
                            0,
                            _pinEntry.length - 1,
                          );
                        });
                      }
                    },
                    child: const SizedBox(
                      width: 68,
                      height: 56,
                      child: Center(
                        child: Icon(
                          CupertinoIcons.delete_left,
                          color: AppTheme.navy,
                          size: 22,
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
    );
  }

  Widget _buildEmptyState(AppStrings str) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.electricBlue.withValues(alpha: 0.09),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                CupertinoIcons.photo_camera_solid,
                size: 46,
                color: AppTheme.electricBlue,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              str.t('no_photos'),
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              str.t('no_photos_body'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.navyMuted,
              ),
            ),
            if (widget.onStartCamera != null) ...<Widget>[
              const SizedBox(height: 18),
              CupertinoButton.filled(
                borderRadius: BorderRadius.circular(26),
                onPressed: widget.onStartCamera,
                child: Text(str.t('back_to_home')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GalleryTile extends StatelessWidget {
  const _GalleryTile({
    required this.photo,
    required this.dateLabel,
    required this.selectionMode,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final CapturedPhoto photo;
  final String dateLabel;
  final bool selectionMode;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final pct = (photo.happyScore * 100).clamp(0, 100).round();

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedScale(
        scale: selected ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? AppTheme.electricBlue
                  : CupertinoColors.white.withValues(alpha: 0.92),
              width: selected ? 2.5 : 1.5,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: (selected ? AppTheme.electricBlue : AppTheme.electricBlue)
                    .withValues(alpha: selected ? 0.28 : 0.14),
                blurRadius: selected ? 16 : 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Image.file(
                File(photo.filePath),
                fit: BoxFit.cover,
              ),
              if (selected)
                Container(
                  color: AppTheme.electricBlue.withValues(alpha: 0.16),
                ),
              Positioned(
                left: 6,
                right: 6,
                bottom: 6,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: CupertinoColors.black.withValues(alpha: 0.48),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: CupertinoColors.white.withValues(alpha: 0.22),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            CupertinoIcons.calendar,
                            color: CupertinoColors.white,
                            size: 11,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              dateLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: CupertinoColors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 7,
                right: 7,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: photo.isSmileDetected
                        ? AppTheme.smileGreen
                        : AppTheme.electricBlue,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: CupertinoColors.white.withValues(alpha: 0.88),
                      width: 1.8,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: CupertinoColors.black.withValues(alpha: 0.18),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    '$pct%',
                    style: const TextStyle(
                      color: CupertinoColors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              if (photo.isFavorite && !selectionMode)
                const Positioned(
                  top: 7,
                  left: 7,
                  child: Icon(
                    CupertinoIcons.heart_fill,
                    color: AppTheme.rejectedRed,
                    size: 16,
                  ),
                ),
              if (selectionMode)
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected
                          ? AppTheme.electricBlue
                          : CupertinoColors.black.withValues(alpha: 0.36),
                      border: Border.all(
                        color: CupertinoColors.white,
                        width: 1.8,
                      ),
                    ),
                    child: selected
                        ? const Icon(
                            CupertinoIcons.checkmark_alt,
                            color: CupertinoColors.white,
                            size: 15,
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinKeyButton extends StatelessWidget {
  const _PinKeyButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 68,
        height: 56,
        decoration: BoxDecoration(
          color: CupertinoColors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.skyBorder),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppTheme.navy.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppTheme.navy,
          ),
        ),
      ),
    );
  }
}
