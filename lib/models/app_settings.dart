import 'package:camera/camera.dart';

import '../core/app_localizations.dart';

enum CameraAspectRatioOption {
  ratio4x3('4:3', 3 / 4),
  ratio16x9('16:9', 9 / 16),
  ratio1x1('1:1', 1.0);

  const CameraAspectRatioOption(this.label, this.portraitRatio);

  final String label;
  final double portraitRatio;

  static CameraAspectRatioOption fromLabel(String? label) {
    return CameraAspectRatioOption.values.firstWhere(
      (e) => e.label == label,
      orElse: () => CameraAspectRatioOption.ratio4x3,
    );
  }
}

enum FlashModeOption {
  off('Off', FlashMode.off),
  auto('Auto', FlashMode.auto),
  on('On', FlashMode.always),
  torch('Torch', FlashMode.torch);

  const FlashModeOption(this.label, this.cameraFlashMode);

  final String label;
  final FlashMode cameraFlashMode;

  static FlashModeOption fromLabel(String? label) {
    return FlashModeOption.values.firstWhere(
      (e) => e.label == label,
      orElse: () => FlashModeOption.auto,
    );
  }
}

class AppSettings {
  const AppSettings({
    this.autoCapture = true,
    this.groupSmileMode = false,
    this.bestShotMode = true,
    this.smileSensitivity = 0.70,
    this.captureDelaySeconds = 1.0,
    this.aspectRatio = CameraAspectRatioOption.ratio4x3,
    this.defaultZoom = 1.0,
    this.flashMode = FlashModeOption.auto,
    this.soundAndVibration = true,
    this.showAiHud = false,
    this.galleryPin,
    this.language = AppLanguage.en,
  });

  final bool autoCapture;

  /// When true, all detected faces in the frame must smile before auto-capture.
  final bool groupSmileMode;

  /// When true, captures 2 rapid frames and keeps the sharpest/highest smile.
  final bool bestShotMode;

  /// Slider value 0.20..1.00 (default 0.70 -> maps to exact Python MIN_HAPPY_PROB = 0.58).
  final double smileSensitivity;

  /// Hold duration before auto-capture (default 1.0s -> 10 consecutive passing frames).
  final double captureDelaySeconds;

  final CameraAspectRatioOption aspectRatio;
  final double defaultZoom;
  final FlashModeOption flashMode;
  final bool soundAndVibration;
  final bool showAiHud;
  final String? galleryPin;
  final AppLanguage language;

  bool get isGalleryLocked => galleryPin != null && galleryPin!.length == 4;

  AppStrings get strings => AppStrings.forLanguage(language);

  /// Maps sensitivity [0.20..1.00] smoothly so default 0.70 == 0.58 (`MIN_HAPPY_PROB`).
  double get minHappyProb => (0.86 - 0.40 * smileSensitivity).clamp(0.42, 0.78);

  /// Maps capture delay (seconds) to required consecutive passing frames (~10 fps).
  int get requiredHoldFrames => (captureDelaySeconds * 10).round().clamp(3, 25);

  AppSettings copyWith({
    bool? autoCapture,
    bool? groupSmileMode,
    bool? bestShotMode,
    double? smileSensitivity,
    double? captureDelaySeconds,
    CameraAspectRatioOption? aspectRatio,
    double? defaultZoom,
    FlashModeOption? flashMode,
    bool? soundAndVibration,
    bool? showAiHud,
    String? galleryPin,
    bool clearGalleryPin = false,
    AppLanguage? language,
  }) {
    return AppSettings(
      autoCapture: autoCapture ?? this.autoCapture,
      groupSmileMode: groupSmileMode ?? this.groupSmileMode,
      bestShotMode: bestShotMode ?? this.bestShotMode,
      smileSensitivity: smileSensitivity ?? this.smileSensitivity,
      captureDelaySeconds: captureDelaySeconds ?? this.captureDelaySeconds,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      defaultZoom: defaultZoom ?? this.defaultZoom,
      flashMode: flashMode ?? this.flashMode,
      soundAndVibration: soundAndVibration ?? this.soundAndVibration,
      showAiHud: showAiHud ?? this.showAiHud,
      galleryPin: clearGalleryPin ? null : (galleryPin ?? this.galleryPin),
      language: language ?? this.language,
    );
  }
}
