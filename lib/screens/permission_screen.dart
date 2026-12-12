import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/app_theme.dart';
import '../services/app_services.dart';
import '../widgets/smiley_camera_logo.dart';
import '../widgets/wave_background.dart';
import 'main_shell_screen.dart';

/// Screen 8: Camera & Gallery Permission Screen (Cupertino)
class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  bool _isRequesting = false;
  bool _permanentlyDenied = false;

  Future<void> _requestPermissions() async {
    if (_isRequesting) return;
    setState(() => _isRequesting = true);

    try {
      final settingsService = AppServicesScope.of(context).settings;
      final camStatus = await Permission.camera.request();
      await Gal.requestPermission(toAlbum: true);
      await settingsService.markOnboardingCompleted();

      if (!mounted) return;
      if (camStatus.isGranted) {
        Navigator.of(context).pushReplacement(
          CupertinoPageRoute<void>(
            builder: (_) => const MainShellScreen(),
          ),
        );
      } else if (camStatus.isPermanentlyDenied) {
        setState(() => _permanentlyDenied = true);
      } else {
        final str = AppServicesScope.of(context).settings.strings;
        _showInfoDialog(
          str.t('cam_perm_needed_title'),
          str.t('cam_perm_needed_body'),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRequesting = false);
      }
    }
  }

  void _showLearnMore() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 30),
            decoration: BoxDecoration(
              color: CupertinoColors.white.withValues(alpha: 0.92),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(26)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    AppServicesScope.of(context)
                        .settings
                        .strings
                        .t('privacy_title'),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '• Camera frames are processed strictly offline using YuNet & MobileFaceNet.\n'
                    '• No photos or facial landmarks ever leave your phone.\n'
                    '• Gallery permission is only used when you save photos.',
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.5,
                      color: AppTheme.navyMuted,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton.filled(
                      borderRadius: BorderRadius.circular(26),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(
                        AppServicesScope.of(context).settings.strings.t('got_it'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showInfoDialog(String title, String body) {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(body),
        ),
        actions: <CupertinoDialogAction>[
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              AppServicesScope.of(context).settings.strings.t('ok'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final str = AppServicesScope.of(context).settings.strings;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: CupertinoPageScaffold(
      child: WaveBackground(
        strongBottomWave: true,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              children: <Widget>[
                const Spacer(flex: 2),
                const SmileyCameraLogo(
                  size: 146,
                  showPermissionShield: true,
                ),
                const SizedBox(height: 32),
                Text(
                  str.t('cam_perm_required'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
                    height: 1.2,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  str.t('cam_perm_body'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.45,
                    color: AppTheme.navyMuted,
                  ),
                ),
                const Spacer(flex: 2),
                SizedBox(
                  width: double.infinity,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: const LinearGradient(
                        colors: <Color>[
                          AppTheme.electricBlueLight,
                          AppTheme.electricBlue,
                        ],
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: AppTheme.electricBlue.withValues(alpha: 0.30),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      borderRadius: BorderRadius.circular(30),
                      onPressed: _isRequesting
                          ? null
                          : (_permanentlyDenied
                              ? openAppSettings
                              : _requestPermissions),
                      child: _isRequesting
                          ? const CupertinoActivityIndicator(
                              color: CupertinoColors.white,
                            )
                          : Text(
                              _permanentlyDenied
                                  ? str.t('open_settings')
                                  : str.t('allow_access'),
                              style: const TextStyle(
                                color: CupertinoColors.white,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                CupertinoButton(
                  onPressed: _showLearnMore,
                  child: Text(
                    str.t('learn_privacy'),
                    style: const TextStyle(
                      color: AppTheme.electricBlue,
                      fontWeight: FontWeight.w600,
                      fontSize: 15.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}
