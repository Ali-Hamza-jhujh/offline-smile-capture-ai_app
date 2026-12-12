import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_localizations.dart';
import '../models/app_settings.dart';

class SettingsService extends ChangeNotifier {
  static const String _kAutoCapture = 'auto_capture';
  static const String _kGroupSmileMode = 'group_smile_mode';
  static const String _kBestShotMode = 'best_shot_mode';
  static const String _kSmileSensitivity = 'smile_sensitivity';
  static const String _kCaptureDelay = 'capture_delay_seconds';
  static const String _kAspectRatio = 'aspect_ratio';
  static const String _kDefaultZoom = 'default_zoom';
  static const String _kFlashMode = 'flash_mode';
  static const String _kSoundVibration = 'sound_vibration';
  static const String _kShowAiHud = 'show_ai_hud';
  static const String _kGalleryPin = 'gallery_pin';
  static const String _kLanguage = 'app_language';
  static const String _kOnboardingDone = 'onboarding_completed';

  SharedPreferences? _prefs;
  AppSettings _settings = const AppSettings();
  bool _hasCompletedOnboarding = false;

  AppSettings get settings => _settings;
  AppStrings get strings => _settings.strings;
  bool get hasCompletedOnboarding => _hasCompletedOnboarding;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    final prefs = _prefs!;
    _hasCompletedOnboarding = prefs.getBool(_kOnboardingDone) ?? false;
    _settings = AppSettings(
      autoCapture: prefs.getBool(_kAutoCapture) ?? true,
      groupSmileMode: prefs.getBool(_kGroupSmileMode) ?? false,
      bestShotMode: prefs.getBool(_kBestShotMode) ?? true,
      smileSensitivity: prefs.getDouble(_kSmileSensitivity) ?? 0.70,
      captureDelaySeconds: prefs.getDouble(_kCaptureDelay) ?? 1.0,
      aspectRatio: CameraAspectRatioOption.fromLabel(
        prefs.getString(_kAspectRatio),
      ),
      defaultZoom: prefs.getDouble(_kDefaultZoom) ?? 1.0,
      flashMode: FlashModeOption.fromLabel(prefs.getString(_kFlashMode)),
      soundAndVibration: prefs.getBool(_kSoundVibration) ?? true,
      showAiHud: prefs.getBool(_kShowAiHud) ?? false,
      galleryPin: prefs.getString(_kGalleryPin),
      language: AppLanguage.fromCode(prefs.getString(_kLanguage)),
    );
    notifyListeners();
  }

  Future<void> update(AppSettings next) async {
    _settings = next;
    notifyListeners();
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await Future.wait<bool>(<Future<bool>>[
      prefs.setBool(_kAutoCapture, next.autoCapture),
      prefs.setBool(_kGroupSmileMode, next.groupSmileMode),
      prefs.setBool(_kBestShotMode, next.bestShotMode),
      prefs.setDouble(_kSmileSensitivity, next.smileSensitivity),
      prefs.setDouble(_kCaptureDelay, next.captureDelaySeconds),
      prefs.setString(_kAspectRatio, next.aspectRatio.label),
      prefs.setDouble(_kDefaultZoom, next.defaultZoom),
      prefs.setString(_kFlashMode, next.flashMode.label),
      prefs.setBool(_kSoundVibration, next.soundAndVibration),
      prefs.setBool(_kShowAiHud, next.showAiHud),
      if (next.galleryPin != null)
        prefs.setString(_kGalleryPin, next.galleryPin!)
      else
        prefs.remove(_kGalleryPin),
      prefs.setString(_kLanguage, next.language.code),
    ]);
  }

  Future<void> markOnboardingCompleted() async {
    if (_hasCompletedOnboarding) return;
    _hasCompletedOnboarding = true;
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingDone, true);
  }
}
