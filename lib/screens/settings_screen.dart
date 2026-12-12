import 'dart:ui';

import 'package:flutter/cupertino.dart';

import '../core/app_localizations.dart';
import '../core/app_theme.dart';
import '../models/app_settings.dart';
import '../services/app_services.dart';
import '../services/settings_service.dart';
import '../widgets/glass_picker_dialog.dart';
import '../widgets/glass_surface.dart';
import '../widgets/wave_background.dart';

/// Screen 7: Camera & Smile Detection Settings Screen (Cupertino)
/// Uses the custom glossy PNG icons for every section & setting row.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    this.showAppBarBack = false,
  });

  final bool showAppBarBack;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _cameraSettingsExpanded = true;
  bool _cameraOptionsExpanded = true;

  @override
  Widget build(BuildContext context) {
    final settingsService = AppServicesScope.of(context).settings;

    return CupertinoPageScaffold(
      child: WaveBackground(
        homeMode: true,
        child: SafeArea(
          bottom: false,
          child: AnimatedBuilder(
            animation: settingsService,
            builder: (context, _) {
              final s = settingsService.settings;
              final str = s.strings;
              final sensitivityPct = (s.smileSensitivity * 100).round();

              return ListView(
                padding: EdgeInsets.fromLTRB(
                  18,
                  12,
                  18,
                  MediaQuery.paddingOf(context).bottom + 104,
                ),
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      if (widget.showAppBarBack)
                        CupertinoButton(
                          padding: const EdgeInsets.only(right: 6),
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Icon(
                            CupertinoIcons.back,
                            color: AppTheme.navy,
                            size: 25,
                          ),
                        ),
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: <Color>[
                              AppTheme.electricBlueLight,
                              AppTheme.electricBlue,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: AppTheme.electricBlue.withValues(
                                alpha: 0.28,
                              ),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          CupertinoIcons.gear_solid,
                          color: CupertinoColors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              str.t('settings'),
                              style: const TextStyle(
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.navy,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              str.t('settings_subtitle'),
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppTheme.navyMuted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Collapsible Section 1: Camera Settings
                  _CollapsiblePillHeader(
                    title: str.t('camera_settings'),
                    expanded: _cameraSettingsExpanded,
                    onTap: () => setState(
                      () => _cameraSettingsExpanded = !_cameraSettingsExpanded,
                    ),
                  ),
                  if (_cameraSettingsExpanded) ...<Widget>[
                    const SizedBox(height: 10),
                    _GroupedCard(
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: <Widget>[
                              const _IconBadge(CupertinoIcons.viewfinder),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      str.t('auto_capture'),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                    Text(
                                      str.t('when_smiling'),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.navyMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              CupertinoSwitch(
                                value: s.autoCapture,
                                activeTrackColor: AppTheme.electricBlue,
                                onChanged: (v) => settingsService.update(
                                  s.copyWith(autoCapture: v),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const _CardDivider(),
                        _SliderRow(
                          icon: CupertinoIcons.smiley,
                          title: str.t('smile_sensitivity'),
                          subtitle: str.t('adjust_detection'),
                          valueText: '$sensitivityPct%',
                          value: s.smileSensitivity,
                          min: 0.20,
                          max: 1.00,
                          onChanged: (v) => settingsService.update(
                            s.copyWith(smileSensitivity: v),
                          ),
                        ),
                        const _CardDivider(),
                        _SliderRow(
                          icon: CupertinoIcons.timer,
                          title: str.t('capture_delay'),
                          subtitle: str.t('time_before_capture'),
                          valueText:
                              '${s.captureDelaySeconds.toStringAsFixed(s.captureDelaySeconds % 1 == 0 ? 0 : 1)}s',
                          value: s.captureDelaySeconds,
                          min: 0.3,
                          max: 2.5,
                          onChanged: (v) => settingsService.update(
                            s.copyWith(captureDelaySeconds: v),
                          ),
                        ),
                        const _CardDivider(),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: <Widget>[
                              const _IconBadge(CupertinoIcons.person_2_fill),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      str.t('group_smile_mode'),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                    Text(
                                      str.t('group_smile_sub'),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.navyMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              CupertinoSwitch(
                                value: s.groupSmileMode,
                                activeTrackColor: AppTheme.electricBlue,
                                onChanged: (v) => settingsService.update(
                                  s.copyWith(groupSmileMode: v),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const _CardDivider(),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: <Widget>[
                              const _IconBadge(CupertinoIcons.sparkles),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      str.t('best_shot_mode'),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                    Text(
                                      str.t('best_shot_sub'),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.navyMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              CupertinoSwitch(
                                value: s.bestShotMode,
                                activeTrackColor: AppTheme.electricBlue,
                                onChanged: (v) => settingsService.update(
                                  s.copyWith(bestShotMode: v),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const _CardDivider(),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: <Widget>[
                              const _IconBadge(CupertinoIcons.waveform_path_ecg),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      str.t('live_ai_hud'),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                    Text(
                                      str.t('live_ai_hud_sub'),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.navyMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              CupertinoSwitch(
                                value: s.showAiHud,
                                activeTrackColor: AppTheme.electricBlue,
                                onChanged: (v) => settingsService.update(
                                  s.copyWith(showAiHud: v),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Collapsible Section 2: Camera Options
                  _CollapsiblePillHeader(
                    title: str.t('camera_options'),
                    expanded: _cameraOptionsExpanded,
                    onTap: () => setState(
                      () => _cameraOptionsExpanded = !_cameraOptionsExpanded,
                    ),
                  ),
                  if (_cameraOptionsExpanded) ...<Widget>[
                    const SizedBox(height: 10),
                    _GroupedCard(
                      children: <Widget>[
                        _NavRow(
                          icon: CupertinoIcons.zoom_in,
                          title: str.t('zoom_default'),
                          subtitle: str.t('set_initial_zoom'),
                          value: s.defaultZoom == 0.5
                              ? '0.5x'
                              : '${s.defaultZoom.toInt()}x',
                          onTap: () =>
                              _pickDefaultZoom(context, settingsService, s),
                        ),
                        const _CardDivider(),
                        _NavRow(
                          icon: CupertinoIcons.crop,
                          title: str.t('aspect_ratio'),
                          subtitle: str.t('choose_ratio'),
                          value: s.aspectRatio.label,
                          onTap: () =>
                              _pickAspectRatio(context, settingsService, s),
                        ),
                        const _CardDivider(),
                        _NavRow(
                          icon: CupertinoIcons.bolt_fill,
                          title: str.t('flash_mode'),
                          subtitle: str.t('use_flash'),
                          value: _flashLabel(str, s.flashMode),
                          onTap: () =>
                              _pickFlashMode(context, settingsService, s),
                        ),
                        const _CardDivider(),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          child: Row(
                            children: <Widget>[
                              const _IconBadge(
                                CupertinoIcons.speaker_2_fill,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      str.t('sound_vibration'),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                    Text(
                                      str.t('get_audio_feedback'),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.navyMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              CupertinoSwitch(
                                value: s.soundAndVibration,
                                activeTrackColor: AppTheme.electricBlue,
                                onChanged: (v) => settingsService.update(
                                  s.copyWith(soundAndVibration: v),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const _CardDivider(),
                        _NavRow(
                          icon: CupertinoIcons.globe,
                          title: str.t('language'),
                          subtitle: str.t('choose_language'),
                          value: s.language.nativeName,
                          onTap: () =>
                              _pickLanguage(context, settingsService, s),
                        ),
                        const _CardDivider(),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          child: Row(
                            children: <Widget>[
                              const _IconBadge(CupertinoIcons.lock_shield_fill),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      str.t('gallery_lock'),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                    Text(
                                      str.t('gallery_lock_sub'),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.navyMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              CupertinoSwitch(
                                value: s.isGalleryLocked,
                                activeTrackColor: AppTheme.electricBlue,
                                onChanged: (v) async {
                                  if (!v) {
                                    await settingsService.update(
                                      s.copyWith(clearGalleryPin: true),
                                    );
                                  } else {
                                    await _promptSetGalleryPin(
                                      context,
                                      settingsService,
                                      s,
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 14),
                  _GroupedCard(
                    children: <Widget>[
                      _NavRow(
                        icon: CupertinoIcons.info_circle_fill,
                        title: str.t('about_app'),
                        subtitle: str.t('version_info'),
                        value: '',
                        onTap: () => _showAboutDialog(context),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _promptSetGalleryPin(
    BuildContext context,
    SettingsService service,
    AppSettings s,
  ) async {
    final controller = TextEditingController();
    final pin = await showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Set Gallery Passcode',
      barrierColor: CupertinoColors.black.withValues(alpha: 0.34),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, _, _) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeIn,
        );
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 1.07, end: 1.0).animate(curved),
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
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                          child: Column(
                            children: <Widget>[
                              Text(
                                s.strings.t('set_pin_title'),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: CupertinoColors.black,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                s.strings.t('set_pin_body'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF3C3C43),
                                  fontWeight: FontWeight.w400,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                              const SizedBox(height: 12),
                              CupertinoTextField(
                                controller: controller,
                                autofocus: true,
                                keyboardType: TextInputType.number,
                                maxLength: 4,
                                obscureText: true,
                                textAlign: TextAlign.center,
                                placeholder: '4-digit PIN',
                                style: const TextStyle(
                                  fontSize: 18,
                                  letterSpacing: 6,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(height: 0.5, color: const Color(0x2E3C3C43)),
                        SizedBox(
                          height: 45,
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  borderRadius: BorderRadius.zero,
                                  onPressed: () => Navigator.of(ctx).pop(),
                                  child: Text(
                                    s.strings.t('cancel'),
                                    style: const TextStyle(
                                      fontSize: 17,
                                      color: AppTheme.electricBlue,
                                    ),
                                  ),
                                ),
                              ),
                              Container(
                                width: 0.5,
                                color: const Color(0x2E3C3C43),
                              ),
                              Expanded(
                                child: CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  borderRadius: BorderRadius.zero,
                                  onPressed: () {
                                    final text = controller.text.trim();
                                    if (RegExp(r'^\d{4}$').hasMatch(text)) {
                                      Navigator.of(ctx).pop(text);
                                    }
                                  },
                                  child: Text(
                                    s.strings.t('save'),
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.electricBlue,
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
    controller.dispose();
    if (pin != null && pin.length == 4) {
      await service.update(s.copyWith(galleryPin: pin));
    }
  }

  Future<void> _pickAspectRatio(
    BuildContext context,
    SettingsService service,
    AppSettings s,
  ) async {
    final chosen = await showGlassPickerDialog<CameraAspectRatioOption>(
      context: context,
      title: s.strings.t('aspect_ratio'),
      headerIcon: CupertinoIcons.crop,
      selectedValue: s.aspectRatio,
      cancelLabel: s.strings.t('cancel'),
      options: CameraAspectRatioOption.values
          .map(
            (opt) => GlassPickerOption<CameraAspectRatioOption>(
              value: opt,
              label: opt.label,
            ),
          )
          .toList(),
    );
    if (chosen != null) {
      await service.update(s.copyWith(aspectRatio: chosen));
    }
  }

  Future<void> _pickDefaultZoom(
    BuildContext context,
    SettingsService service,
    AppSettings s,
  ) async {
    final chosen = await showGlassPickerDialog<double>(
      context: context,
      title: s.strings.t('zoom_default'),
      headerIcon: CupertinoIcons.zoom_in,
      selectedValue: s.defaultZoom,
      cancelLabel: s.strings.t('cancel'),
      options: const <double>[0.5, 1.0, 2.0]
          .map(
            (z) => GlassPickerOption<double>(
              value: z,
              label: z == 0.5 ? '0.5x' : '${z.toInt()}x',
            ),
          )
          .toList(),
    );
    if (chosen != null) {
      await service.update(s.copyWith(defaultZoom: chosen));
    }
  }

  String _flashLabel(AppStrings str, FlashModeOption opt) {
    switch (opt) {
      case FlashModeOption.off:
        return str.t('flash_off');
      case FlashModeOption.auto:
        return str.t('flash_auto');
      case FlashModeOption.on:
        return str.t('flash_on');
      case FlashModeOption.torch:
        return str.t('flash_torch');
    }
  }

  Future<void> _pickFlashMode(
    BuildContext context,
    SettingsService service,
    AppSettings s,
  ) async {
    final chosen = await showGlassPickerDialog<FlashModeOption>(
      context: context,
      title: s.strings.t('flash_mode'),
      headerIcon: CupertinoIcons.bolt_fill,
      selectedValue: s.flashMode,
      cancelLabel: s.strings.t('cancel'),
      options: FlashModeOption.values
          .map(
            (opt) => GlassPickerOption<FlashModeOption>(
              value: opt,
              label: _flashLabel(s.strings, opt),
            ),
          )
          .toList(),
    );
    if (chosen != null) {
      await service.update(s.copyWith(flashMode: chosen));
    }
  }

  Future<void> _pickLanguage(
    BuildContext context,
    SettingsService service,
    AppSettings s,
  ) async {
    final chosen = await showGlassPickerDialog<AppLanguage>(
      context: context,
      title: s.strings.t('language'),
      headerIcon: CupertinoIcons.globe,
      selectedValue: s.language,
      cancelLabel: s.strings.t('cancel'),
      options: AppLanguage.values
          .map(
            (lang) => GlassPickerOption<AppLanguage>(
              value: lang,
              label: lang.nativeName,
              subtitle: lang.englishName,
            ),
          )
          .toList(),
    );
    if (chosen != null) {
      await service.update(s.copyWith(language: chosen));
    }
  }

  void _showAboutDialog(BuildContext context) {
    final str = AppServicesScope.of(context).settings.strings;
    showCupertinoDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                decoration: BoxDecoration(
                  color: CupertinoColors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: AppTheme.skyBorder),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: AppTheme.navy.withValues(alpha: 0.18),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Image.asset(
                      'assets/icon/glossy_camera_icon.png',
                      width: 74,
                      height: 62,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'SmileSnap AI',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      str.t('version_label'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.electricBlue,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      str.t('about_body'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.navyMuted,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: AppTheme.skySurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.skyBorder),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '• Smart Smile AI: Filters out talking or surprise for natural smile shots.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.navy,
                              decoration: TextDecoration.none,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            '• 100% Private: Works completely offline — your photos never leave your phone.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.navy,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: GestureDetector(
                        onTap: () => Navigator.of(ctx).pop(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            gradient: const LinearGradient(
                              colors: <Color>[
                                AppTheme.electricBlueLight,
                                AppTheme.electricBlue,
                              ],
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            str.t('ok'),
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: CupertinoColors.white,
                              decoration: TextDecoration.none,
                            ),
                          ),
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
    );
  }
}

class _CollapsiblePillHeader extends StatelessWidget {
  const _CollapsiblePillHeader({
    required this.title,
    required this.expanded,
    required this.onTap,
  });

  final String title;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SpringTapScale(
      onTap: onTap,
      child: GlassSurface(
        borderRadius: 18,
        blurSigma: 16,
        tintColor: const Color(0xFFDCEAFF),
        borderColor: CupertinoColors.white.withValues(alpha: 0.88),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppTheme.electricBlue.withValues(alpha: 0.07),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        child: Row(
          children: <Widget>[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: AppTheme.electricBlue,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                CupertinoIcons.camera_fill,
                color: CupertinoColors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.navy,
                ),
              ),
            ),
            AnimatedRotation(
              turns: expanded ? 0.0 : 0.5,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: const Icon(
                CupertinoIcons.chevron_up,
                color: AppTheme.navy,
                size: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: const Color(0xFFEAF2FF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: AppTheme.electricBlue, size: 21),
    );
  }
}

class _GroupedCard extends StatelessWidget {
  const _GroupedCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: 22,
      blurSigma: 18,
      borderColor: CupertinoColors.white.withValues(alpha: 0.90),
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: AppTheme.navy.withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
      child: Column(children: children),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              _IconBadge(icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navy,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.navyMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                valueText,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.electricBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 52),
            child: SizedBox(
              width: double.infinity,
              child: CupertinoSlider(
                value: value,
                min: min,
                max: max,
                activeColor: AppTheme.electricBlue,
                thumbColor: AppTheme.electricBlue,
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 0.7,
      margin: const EdgeInsets.only(left: 66),
      color: AppTheme.skyBorder,
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: <Widget>[
            _IconBadge(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.navyMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (value.isNotEmpty) ...<Widget>[
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14.5,
                  color: AppTheme.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
            ],
            const Icon(
              CupertinoIcons.chevron_forward,
              color: AppTheme.navyMuted,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
