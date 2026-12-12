import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/captured_photo.dart';

enum GalleryFilter {
  all('All'),
  favorites('Favorites'),
  today('Today'),
  thisWeek('This Week'),
  thisMonth('This Month');

  const GalleryFilter(this.label);
  final String label;
}

enum GallerySort {
  newest('Newest'),
  highestSmile('Top Smiles'),
  autoOnly('Auto-Captured');

  const GallerySort(this.label);
  final String label;
}

enum PolaroidFrameStyle {
  classicStudio('Pure White', 'Soft studio • Crisp white print'),
  appleGlass('iOS Glass', 'Frosted glass • Blue-indigo glow'),
  kodakFilm('Cinema', 'Matte carbon • Warm amber trim'),
  washiScrapbook('Linen', 'Champagne mat • Warm ivory print'),
  midnightGold('Luxe Gold', 'Obsidian mat • Gold foil trim'),
  neonCyber('Aurora', 'Violet-cyan aura • Modern rim'),
  sunsetAura('Sunset', 'Peach-rose aura • Studio card'),
  galleryMat('Museum', 'Architectural double-bevel mat'),
  viewfinderPro('Pro Cam', 'Titanium frame • Precision ticks'),
  sakuraBlush('Blossom', 'Blush-lavender • Pearl print'),
  retroSepia('Sandstone', 'Desert sand • Espresso print'),
  emeraldBotanic('Emerald', 'Deep forest • Alabaster trim');

  const PolaroidFrameStyle(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

enum _PolaroidDecoration {
  none,
  goldCorners,
  neonGlow,
  museumMat,
  viewfinderHud,
}

class _PolaroidPalette {
  const _PolaroidPalette({
    required this.bgTop,
    required this.bgBottom,
    required this.shadowFar,
    required this.shadowNear,
    required this.card,
    required this.innerBorder,
    required this.title,
    required this.date,
    required this.badge,
    this.cardBorder,
    this.decoration = _PolaroidDecoration.none,
  });

  final img.ColorRgb8 bgTop;
  final img.ColorRgb8 bgBottom;
  final img.ColorRgb8 shadowFar;
  final img.ColorRgb8 shadowNear;
  final img.ColorRgb8 card;
  final img.ColorRgb8 innerBorder;
  final img.ColorRgb8 title;
  final img.ColorRgb8 date;
  final img.ColorRgb8 badge;
  final img.ColorRgb8? cardBorder;
  final _PolaroidDecoration decoration;
}

_PolaroidPalette _paletteFor(PolaroidFrameStyle style, int happyPct) {
  switch (style) {
    case PolaroidFrameStyle.classicStudio:
      return _PolaroidPalette(
        bgTop: img.ColorRgb8(232, 240, 254),
        bgBottom: img.ColorRgb8(214, 228, 252),
        shadowFar: img.ColorRgb8(186, 204, 232),
        shadowNear: img.ColorRgb8(204, 218, 242),
        card: img.ColorRgb8(255, 255, 255),
        innerBorder: img.ColorRgb8(220, 231, 254),
        title: img.ColorRgb8(14, 27, 58),
        date: img.ColorRgb8(71, 85, 105),
        badge: happyPct >= 50
            ? img.ColorRgb8(52, 199, 89)
            : img.ColorRgb8(22, 104, 243),
      );
    case PolaroidFrameStyle.appleGlass:
      return _PolaroidPalette(
        bgTop: img.ColorRgb8(22, 104, 243),
        bgBottom: img.ColorRgb8(94, 92, 230),
        shadowFar: img.ColorRgb8(16, 48, 128),
        shadowNear: img.ColorRgb8(28, 72, 175),
        card: img.ColorRgb8(238, 245, 255),
        cardBorder: img.ColorRgb8(255, 255, 255),
        innerBorder: img.ColorRgb8(191, 219, 254),
        title: img.ColorRgb8(15, 23, 42),
        date: img.ColorRgb8(51, 65, 85),
        badge: img.ColorRgb8(0, 122, 255),
      );
    case PolaroidFrameStyle.kodakFilm:
      return _PolaroidPalette(
        bgTop: img.ColorRgb8(18, 18, 22),
        bgBottom: img.ColorRgb8(30, 30, 36),
        shadowFar: img.ColorRgb8(5, 5, 7),
        shadowNear: img.ColorRgb8(10, 10, 14),
        card: img.ColorRgb8(28, 28, 32),
        cardBorder: img.ColorRgb8(72, 72, 80),
        innerBorder: img.ColorRgb8(245, 158, 11),
        title: img.ColorRgb8(250, 250, 250),
        date: img.ColorRgb8(161, 161, 170),
        badge: img.ColorRgb8(217, 119, 6),
      );
    case PolaroidFrameStyle.washiScrapbook:
      return _PolaroidPalette(
        bgTop: img.ColorRgb8(244, 238, 229),
        bgBottom: img.ColorRgb8(232, 223, 210),
        shadowFar: img.ColorRgb8(196, 184, 168),
        shadowNear: img.ColorRgb8(214, 203, 188),
        card: img.ColorRgb8(255, 253, 249),
        cardBorder: img.ColorRgb8(224, 214, 198),
        innerBorder: img.ColorRgb8(198, 178, 152),
        title: img.ColorRgb8(68, 49, 38),
        date: img.ColorRgb8(120, 96, 82),
        badge: img.ColorRgb8(180, 112, 72),
      );
    case PolaroidFrameStyle.midnightGold:
      return _PolaroidPalette(
        bgTop: img.ColorRgb8(11, 17, 32),
        bgBottom: img.ColorRgb8(24, 20, 42),
        shadowFar: img.ColorRgb8(4, 7, 13),
        shadowNear: img.ColorRgb8(8, 13, 26),
        card: img.ColorRgb8(20, 26, 44),
        cardBorder: img.ColorRgb8(212, 175, 55),
        innerBorder: img.ColorRgb8(234, 179, 8),
        title: img.ColorRgb8(250, 240, 202),
        date: img.ColorRgb8(203, 213, 225),
        badge: img.ColorRgb8(212, 175, 55),
        decoration: _PolaroidDecoration.goldCorners,
      );
    case PolaroidFrameStyle.neonCyber:
      return _PolaroidPalette(
        bgTop: img.ColorRgb8(10, 8, 28),
        bgBottom: img.ColorRgb8(28, 10, 48),
        shadowFar: img.ColorRgb8(4, 4, 12),
        shadowNear: img.ColorRgb8(16, 12, 36),
        card: img.ColorRgb8(15, 23, 42),
        cardBorder: img.ColorRgb8(34, 211, 238),
        innerBorder: img.ColorRgb8(232, 121, 249),
        title: img.ColorRgb8(103, 232, 249),
        date: img.ColorRgb8(240, 171, 252),
        badge: img.ColorRgb8(217, 70, 239),
        decoration: _PolaroidDecoration.neonGlow,
      );
    case PolaroidFrameStyle.sunsetAura:
      return _PolaroidPalette(
        bgTop: img.ColorRgb8(253, 186, 116),
        bgBottom: img.ColorRgb8(244, 114, 182),
        shadowFar: img.ColorRgb8(190, 92, 146),
        shadowNear: img.ColorRgb8(219, 112, 165),
        card: img.ColorRgb8(255, 250, 247),
        cardBorder: img.ColorRgb8(254, 215, 170),
        innerBorder: img.ColorRgb8(251, 146, 60),
        title: img.ColorRgb8(124, 45, 18),
        date: img.ColorRgb8(157, 23, 77),
        badge: img.ColorRgb8(249, 115, 22),
      );
    case PolaroidFrameStyle.galleryMat:
      return _PolaroidPalette(
        bgTop: img.ColorRgb8(226, 232, 240),
        bgBottom: img.ColorRgb8(203, 213, 225),
        shadowFar: img.ColorRgb8(148, 163, 184),
        shadowNear: img.ColorRgb8(176, 188, 204),
        card: img.ColorRgb8(250, 250, 249),
        cardBorder: img.ColorRgb8(148, 163, 184),
        innerBorder: img.ColorRgb8(100, 116, 139),
        title: img.ColorRgb8(15, 23, 42),
        date: img.ColorRgb8(100, 116, 139),
        badge: img.ColorRgb8(30, 41, 59),
        decoration: _PolaroidDecoration.museumMat,
      );
    case PolaroidFrameStyle.viewfinderPro:
      return _PolaroidPalette(
        bgTop: img.ColorRgb8(17, 24, 39),
        bgBottom: img.ColorRgb8(3, 7, 18),
        shadowFar: img.ColorRgb8(0, 0, 0),
        shadowNear: img.ColorRgb8(9, 13, 22),
        card: img.ColorRgb8(28, 34, 46),
        cardBorder: img.ColorRgb8(75, 85, 99),
        innerBorder: img.ColorRgb8(250, 204, 21),
        title: img.ColorRgb8(249, 250, 251),
        date: img.ColorRgb8(250, 204, 21),
        badge: img.ColorRgb8(22, 163, 74),
        decoration: _PolaroidDecoration.viewfinderHud,
      );
    case PolaroidFrameStyle.sakuraBlush:
      return _PolaroidPalette(
        bgTop: img.ColorRgb8(253, 224, 239),
        bgBottom: img.ColorRgb8(233, 213, 255),
        shadowFar: img.ColorRgb8(209, 180, 224),
        shadowNear: img.ColorRgb8(226, 198, 238),
        card: img.ColorRgb8(255, 249, 252),
        cardBorder: img.ColorRgb8(244, 114, 182),
        innerBorder: img.ColorRgb8(249, 168, 212),
        title: img.ColorRgb8(131, 24, 67),
        date: img.ColorRgb8(107, 33, 168),
        badge: img.ColorRgb8(236, 72, 153),
      );
    case PolaroidFrameStyle.retroSepia:
      return _PolaroidPalette(
        bgTop: img.ColorRgb8(236, 224, 206),
        bgBottom: img.ColorRgb8(218, 200, 176),
        shadowFar: img.ColorRgb8(178, 160, 136),
        shadowNear: img.ColorRgb8(198, 180, 156),
        card: img.ColorRgb8(253, 249, 240),
        cardBorder: img.ColorRgb8(212, 194, 168),
        innerBorder: img.ColorRgb8(180, 120, 62),
        title: img.ColorRgb8(69, 34, 14),
        date: img.ColorRgb8(120, 74, 42),
        badge: img.ColorRgb8(180, 83, 9),
      );
    case PolaroidFrameStyle.emeraldBotanic:
      return _PolaroidPalette(
        bgTop: img.ColorRgb8(20, 83, 45),
        bgBottom: img.ColorRgb8(6, 78, 59),
        shadowFar: img.ColorRgb8(4, 38, 24),
        shadowNear: img.ColorRgb8(10, 56, 36),
        card: img.ColorRgb8(247, 250, 247),
        cardBorder: img.ColorRgb8(52, 211, 153),
        innerBorder: img.ColorRgb8(16, 185, 129),
        title: img.ColorRgb8(6, 78, 59),
        date: img.ColorRgb8(4, 120, 87),
        badge: img.ColorRgb8(5, 150, 105),
      );
  }
}

void _fillVerticalGradient(
  img.Image canvas,
  img.ColorRgb8 top,
  img.ColorRgb8 bottom,
) {
  final h = canvas.height;
  final w = canvas.width;
  for (var y = 0; y < h; y++) {
    final t = h <= 1 ? 0.0 : y / (h - 1);
    final r = (top.r + (bottom.r - top.r) * t).round();
    final g = (top.g + (bottom.g - top.g) * t).round();
    final b = (top.b + (bottom.b - top.b) * t).round();
    final rowColor = img.ColorRgb8(r, g, b);
    for (var x = 0; x < w; x++) {
      canvas.setPixel(x, y, rowColor);
    }
  }
}

class PhotoStorageService extends ChangeNotifier {
  static const String _capturesDirName = 'captures';
  static const String _indexFileName = 'captures_index.json';

  Directory? _capturesDir;
  File? _indexFile;
  final List<CapturedPhoto> _photos = <CapturedPhoto>[];

  List<CapturedPhoto> get photos => List<CapturedPhoto>.unmodifiable(_photos);
  CapturedPhoto? get latestPhoto => _photos.isNotEmpty ? _photos.first : null;

  Future<void> initialize() async {
    final appDocDir = await getApplicationDocumentsDirectory();
    _capturesDir = Directory('${appDocDir.path}/$_capturesDirName');
    if (!await _capturesDir!.exists()) {
      await _capturesDir!.create(recursive: true);
    }
    _indexFile = File('${_capturesDir!.path}/$_indexFileName');
    await _loadIndex();
  }

  Future<void> _loadIndex() async {
    _photos.clear();
    final file = _indexFile;
    if (file == null || !await file.exists()) {
      notifyListeners();
      return;
    }

    try {
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw) as List<dynamic>;
      for (final item in decoded) {
        final photo = CapturedPhoto.fromJson(item as Map<String, dynamic>);
        if (await File(photo.filePath).exists()) {
          _photos.add(photo);
        }
      }
      _photos.sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
    } catch (e) {
      debugPrint('Failed to load gallery index: $e');
    }
    notifyListeners();
  }

  Future<void> _persistIndex() async {
    final file = _indexFile;
    if (file == null) return;
    final encoded = jsonEncode(_photos.map((p) => p.toJson()).toList());
    await file.writeAsString(encoded);
  }

  /// Copies a captured JPEG from temporary camera output into persistent `./captures`
  /// with clean timestamp naming (`smile_YYYYMMDD_HHMMSS_mmm.jpg`).
  Future<CapturedPhoto> saveCapture({
    required String sourcePath,
    required double happyScore,
    required double happyEma,
    required String topExpression,
    required double mouthWidthRatio,
    required bool autoCaptured,
  }) async {
    if (_capturesDir == null) {
      await initialize();
    }

    final now = DateTime.now();
    final stamp =
        '${now.year.toString().padLeft(4, '0')}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}_'
        '${now.millisecond.toString().padLeft(3, '0')}';

    final id = 'smile_$stamp';
    final destPath = '${_capturesDir!.path}/$id.jpg';
    await File(sourcePath).copy(destPath);
    if (sourcePath != destPath) {
      try {
        await File(sourcePath).delete();
      } catch (_) {}
    }

    final entry = CapturedPhoto(
      id: id,
      filePath: destPath,
      capturedAt: now,
      happyScore: happyScore,
      happyEma: happyEma,
      topExpression: topExpression,
      mouthWidthRatio: mouthWidthRatio,
      autoCaptured: autoCaptured,
    );

    _photos.insert(0, entry);
    await _persistIndex();
    notifyListeners();
    return entry;
  }

  Future<bool> saveToSystemGallery(CapturedPhoto photo) async {
    final hasPerm = await Gal.hasPermission(toAlbum: true);
    if (!hasPerm) {
      final granted = await Gal.requestPermission(toAlbum: true);
      if (!granted) return false;
    }

    await Gal.putImage(photo.filePath, album: 'Smile Capture');
    final idx = _photos.indexWhere((p) => p.id == photo.id);
    if (idx != -1) {
      _photos[idx] = _photos[idx].copyWith(savedToSystemGallery: true);
      await _persistIndex();
      notifyListeners();
    }
    return true;
  }

  Future<int> saveMultipleToSystemGallery(
    Iterable<CapturedPhoto> targets,
  ) async {
    final list = targets.toList(growable: false);
    if (list.isEmpty) return 0;

    final hasPerm = await Gal.hasPermission(toAlbum: true);
    if (!hasPerm) {
      final granted = await Gal.requestPermission(toAlbum: true);
      if (!granted) return 0;
    }

    int savedCount = 0;
    for (final photo in list) {
      await Gal.putImage(photo.filePath, album: 'Smile Capture');
      final idx = _photos.indexWhere((p) => p.id == photo.id);
      if (idx != -1) {
        _photos[idx] = _photos[idx].copyWith(savedToSystemGallery: true);
      }
      savedCount++;
    }
    if (savedCount > 0) {
      await _persistIndex();
      notifyListeners();
    }
    return savedCount;
  }

  Future<void> sharePhoto(CapturedPhoto photo) async {
    final pct = (photo.happyScore * 100).round();
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(photo.filePath)],
        text: 'Captured with Smile Capture ($pct% Happy)!',
      ),
    );
  }

  Future<void> sharePhotos(Iterable<CapturedPhoto> targets) async {
    final list = targets.toList(growable: false);
    if (list.isEmpty) return;
    if (list.length == 1) {
      await sharePhoto(list.first);
      return;
    }
    await SharePlus.instance.share(
      ShareParams(
        files: list.map((p) => XFile(p.filePath)).toList(growable: false),
        text: 'Shared ${list.length} smile photos from SmileSnap AI!',
      ),
    );
  }

  Future<void> deletePhoto(CapturedPhoto photo) async {
    _photos.removeWhere((p) => p.id == photo.id);
    final file = File(photo.filePath);
    if (await file.exists()) {
      await file.delete();
    }
    await _persistIndex();
    notifyListeners();
  }

  Future<int> deletePhotos(Iterable<CapturedPhoto> targets) async {
    final targetList = targets.toList(growable: false);
    if (targetList.isEmpty) return 0;

    final ids = targetList.map((p) => p.id).toSet();
    _photos.removeWhere((p) => ids.contains(p.id));
    for (final photo in targetList) {
      final file = File(photo.filePath);
      if (await file.exists()) {
        await file.delete();
      }
    }
    await _persistIndex();
    notifyListeners();
    return targetList.length;
  }

  List<CapturedPhoto> filterAndSort(
    GalleryFilter filter,
    GallerySort sort,
  ) {
    var list = List<CapturedPhoto>.from(filterBy(filter));
    switch (sort) {
      case GallerySort.newest:
        list.sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
      case GallerySort.highestSmile:
        list.sort((a, b) => b.happyScore.compareTo(a.happyScore));
      case GallerySort.autoOnly:
        list = list.where((p) => p.autoCaptured).toList(growable: false);
    }
    return list;
  }

  Future<CapturedPhoto> toggleFavorite(CapturedPhoto photo) async {
    final idx = _photos.indexWhere((p) => p.id == photo.id);
    if (idx == -1) return photo;
    final updated = _photos[idx].copyWith(isFavorite: !_photos[idx].isFavorite);
    _photos[idx] = updated;
    await _persistIndex();
    notifyListeners();
    return updated;
  }

  /// Renders a Polaroid-framed JPEG in an isolate and saves it to the
  /// system gallery.
  Future<bool> exportPolaroidToSystemGallery(
    CapturedPhoto photo, {
    PolaroidFrameStyle style = PolaroidFrameStyle.classicStudio,
  }) async {
    final hasPerm = await Gal.hasPermission(toAlbum: true);
    if (!hasPerm) {
      final granted = await Gal.requestPermission(toAlbum: true);
      if (!granted) return false;
    }

    final bytes = await File(photo.filePath).readAsBytes();
    final pct = (photo.happyScore * 100).round().clamp(0, 100);
    final dateText =
        '${photo.capturedAt.year}-${photo.capturedAt.month.toString().padLeft(2, '0')}-${photo.capturedAt.day.toString().padLeft(2, '0')}';

    final outBytes = await Isolate.run(() {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;
      final upright = img.bakeOrientation(decoded);
      final resized = img.copyResize(
        upright,
        width: 780,
        interpolation: img.Interpolation.linear,
      );

      final palette = _paletteFor(style, pct);
      const outerPad = 48;
      const cardPad = 34;
      const bottomPad = 148;
      final cardW = resized.width + cardPad * 2;
      final cardH = resized.height + cardPad + bottomPad;
      final canvasW = cardW + outerPad * 2;
      final canvasH = cardH + outerPad * 2;

      final canvas = img.Image(width: canvasW, height: canvasH);
      _fillVerticalGradient(canvas, palette.bgTop, palette.bgBottom);

      // Subtle 3D drop shadow behind the Polaroid card
      img.fillRect(
        canvas,
        x1: outerPad + 10,
        y1: outerPad + 14,
        x2: outerPad + cardW + 10,
        y2: outerPad + cardH + 14,
        color: palette.shadowFar,
      );
      img.fillRect(
        canvas,
        x1: outerPad + 5,
        y1: outerPad + 7,
        x2: outerPad + cardW + 5,
        y2: outerPad + cardH + 7,
        color: palette.shadowNear,
      );

      // Polaroid print card
      img.fillRect(
        canvas,
        x1: outerPad,
        y1: outerPad,
        x2: outerPad + cardW,
        y2: outerPad + cardH,
        color: palette.card,
      );

      if (palette.cardBorder != null) {
        img.drawRect(
          canvas,
          x1: outerPad,
          y1: outerPad,
          x2: outerPad + cardW,
          y2: outerPad + cardH,
          color: palette.cardBorder!,
          thickness: 3,
        );
      }

      // Inner frame border around the photo
      final photoX = outerPad + cardPad;
      final photoY = outerPad + cardPad;
      img.drawRect(
        canvas,
        x1: photoX - 2,
        y1: photoY - 2,
        x2: photoX + resized.width + 2,
        y2: photoY + resized.height + 2,
        color: palette.innerBorder,
        thickness: 2,
      );
      img.compositeImage(canvas, resized, dstX: photoX, dstY: photoY);

      // Style-specific structural decorations
      switch (palette.decoration) {
        case _PolaroidDecoration.goldCorners:
        case _PolaroidDecoration.viewfinderHud:
          final bracketColor = palette.innerBorder;
          const bLen = 28;
          // Top-left
          img.fillRect(
            canvas,
            x1: photoX - 8,
            y1: photoY - 8,
            x2: photoX - 8 + bLen,
            y2: photoY - 4,
            color: bracketColor,
          );
          img.fillRect(
            canvas,
            x1: photoX - 8,
            y1: photoY - 8,
            x2: photoX - 4,
            y2: photoY - 8 + bLen,
            color: bracketColor,
          );
          // Top-right
          img.fillRect(
            canvas,
            x1: photoX + resized.width + 8 - bLen,
            y1: photoY - 8,
            x2: photoX + resized.width + 8,
            y2: photoY - 4,
            color: bracketColor,
          );
          img.fillRect(
            canvas,
            x1: photoX + resized.width + 4,
            y1: photoY - 8,
            x2: photoX + resized.width + 8,
            y2: photoY - 8 + bLen,
            color: bracketColor,
          );
          // Bottom-left
          img.fillRect(
            canvas,
            x1: photoX - 8,
            y1: photoY + resized.height + 4,
            x2: photoX - 8 + bLen,
            y2: photoY + resized.height + 8,
            color: bracketColor,
          );
          img.fillRect(
            canvas,
            x1: photoX - 8,
            y1: photoY + resized.height + 8 - bLen,
            x2: photoX - 4,
            y2: photoY + resized.height + 8,
            color: bracketColor,
          );
          // Bottom-right
          img.fillRect(
            canvas,
            x1: photoX + resized.width + 8 - bLen,
            y1: photoY + resized.height + 4,
            x2: photoX + resized.width + 8,
            y2: photoY + resized.height + 8,
            color: bracketColor,
          );
          img.fillRect(
            canvas,
            x1: photoX + resized.width + 4,
            y1: photoY + resized.height + 8 - bLen,
            x2: photoX + resized.width + 8,
            y2: photoY + resized.height + 8,
            color: bracketColor,
          );
        case _PolaroidDecoration.neonGlow:
          img.drawRect(
            canvas,
            x1: outerPad - 4,
            y1: outerPad - 4,
            x2: outerPad + cardW + 4,
            y2: outerPad + cardH + 4,
            color: img.ColorRgb8(232, 121, 249),
            thickness: 2,
          );
        case _PolaroidDecoration.museumMat:
          img.drawRect(
            canvas,
            x1: photoX - 10,
            y1: photoY - 10,
            x2: photoX + resized.width + 10,
            y2: photoY + resized.height + 10,
            color: img.ColorRgb8(203, 213, 225),
            thickness: 2,
          );
        case _PolaroidDecoration.none:
          break;
      }

      // Brand title & date on bottom-left
      final footerTop = photoY + resized.height + 28;
      img.drawString(
        canvas,
        'SmileSnap AI',
        font: img.arial48,
        x: photoX,
        y: footerTop,
        color: palette.title,
      );
      img.drawString(
        canvas,
        dateText,
        font: img.arial24,
        x: photoX + 2,
        y: footerTop + 56,
        color: palette.date,
      );

      // Happy % pill badge on bottom-right
      final badgeText = '$pct% HAPPY';
      const badgeW = 190;
      const badgeH = 52;
      final badgeX = photoX + resized.width - badgeW;
      final badgeY = footerTop + 18;
      img.fillRect(
        canvas,
        x1: badgeX,
        y1: badgeY,
        x2: badgeX + badgeW,
        y2: badgeY + badgeH,
        color: palette.badge,
        radius: 26,
      );
      img.drawString(
        canvas,
        badgeText,
        font: img.arial24,
        x: badgeX + 26,
        y: badgeY + 14,
        color: img.ColorRgb8(255, 255, 255),
      );

      return img.encodeJpg(canvas, quality: 88);
    });

    if (outBytes == null) return false;
    final tempDir = await getTemporaryDirectory();
    final tempFile = File(
      '${tempDir.path}/polaroid_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await tempFile.writeAsBytes(outBytes);
    try {
      await Gal.putImage(tempFile.path, album: 'Smile Capture');
      return true;
    } finally {
      try {
        await tempFile.delete();
      } catch (_) {}
    }
  }

  /// Combines 2–4 selected photos into a clean photo-booth grid/strip collage
  /// and saves it to My Gallery.
  Future<CapturedPhoto?> createCollage(List<CapturedPhoto> selected) async {
    if (selected.length < 2) return null;
    if (_capturesDir == null) {
      await initialize();
    }
    final items = selected.take(4).toList(growable: false);
    final paths = items.map((p) => p.filePath).toList(growable: false);
    final avgHappy =
        items.fold<double>(0.0, (s, p) => s + p.happyScore) / items.length;
    final avgEma =
        items.fold<double>(0.0, (s, p) => s + p.happyEma) / items.length;

    final outBytes = await Isolate.run(() {
      final decodedList = <img.Image>[];
      for (final p in paths) {
        final raw = File(p).readAsBytesSync();
        final dec = img.decodeImage(raw);
        if (dec != null) {
          decodedList.add(img.bakeOrientation(dec));
        }
      }
      if (decodedList.length < 2) return null;

      const cellW = 540;
      const cellH = 540;
      const gap = 24;
      const footerH = 92;
      final cols = decodedList.length == 2 ? 2 : 2;
      final rows = (decodedList.length / 2).ceil();
      final canvasW = gap + cols * (cellW + gap);
      final canvasH = gap + rows * (cellH + gap) + footerH;
      final canvas = img.Image(width: canvasW, height: canvasH);
      img.fill(canvas, color: img.ColorRgb8(243, 247, 255));

      for (int i = 0; i < decodedList.length; i++) {
        final r = i ~/ cols;
        final c = i % cols;
        final cropped = img.copyResizeCropSquare(
          decodedList[i],
          size: cellW,
          interpolation: img.Interpolation.linear,
        );
        img.compositeImage(
          canvas,
          cropped,
          dstX: gap + c * (cellW + gap),
          dstY: gap + r * (cellH + gap),
        );
      }

      final pct = (avgHappy * 100).round().clamp(0, 100);
      img.drawString(
        canvas,
        'SmileSnap AI Collage  •  Avg $pct% Happy',
        font: img.arial24,
        x: gap,
        y: canvasH - 60,
        color: img.ColorRgb8(14, 27, 58),
      );
      return img.encodeJpg(canvas, quality: 92);
    });

    if (outBytes == null) return null;
    final tempDir = await getTemporaryDirectory();
    final tempPath =
        '${tempDir.path}/collage_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(tempPath).writeAsBytes(outBytes);
    return saveCapture(
      sourcePath: tempPath,
      happyScore: avgHappy,
      happyEma: avgEma,
      topExpression: 'happy',
      mouthWidthRatio: 0.32,
      autoCaptured: false,
    );
  }

  List<CapturedPhoto> filterBy(GalleryFilter filter) {
    final now = DateTime.now();
    switch (filter) {
      case GalleryFilter.all:
        return photos;
      case GalleryFilter.favorites:
        return _photos.where((p) => p.isFavorite).toList(growable: false);
      case GalleryFilter.today:
        return _photos
            .where((p) {
              return p.capturedAt.year == now.year &&
                  p.capturedAt.month == now.month &&
                  p.capturedAt.day == now.day;
            })
            .toList(growable: false);
      case GalleryFilter.thisWeek:
        final cutoff = now.subtract(const Duration(days: 7));
        return _photos
            .where((p) => p.capturedAt.isAfter(cutoff))
            .toList(growable: false);
      case GalleryFilter.thisMonth:
        return _photos
            .where((p) {
              return p.capturedAt.year == now.year &&
                  p.capturedAt.month == now.month;
            })
            .toList(growable: false);
    }
  }
}
