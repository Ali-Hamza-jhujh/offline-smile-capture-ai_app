import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/app_theme.dart';
import '../services/app_services.dart';
import '../widgets/smiley_camera_logo.dart';
import '../widgets/wave_background.dart';
import 'main_shell_screen.dart';
import 'permission_screen.dart';

/// Screen 1: Splash Screen (Cupertino)
/// Matches the exact Splash Screen design: crisp white upper canvas,
/// Smile Camera title + Detect Smile / Capture Memories subtitle,
/// rich layered blue waves at bottom, and white arc spinner inside the wave.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  String _statusKey = 'splash_loading';
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final services = AppServicesScope.of(context);
    try {
      setState(() {
        _errorText = null;
        _statusKey = 'splash_loading';
      });
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        services.storage.initialize(),
        services.ai.initialize(),
        Permission.camera.status,
      ]);
      final camStatus = results[2] as PermissionStatus;

      if (!mounted) return;
      setState(() => _statusKey = 'splash_ready');
      await Future<void>.delayed(const Duration(milliseconds: 350));

      if (!mounted) return;
      final Widget next =
          (camStatus.isGranted || services.settings.hasCompletedOnboarding)
              ? const MainShellScreen()
              : const PermissionScreen();
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          pageBuilder: (_, animation, _) =>
              FadeTransition(opacity: animation, child: next),
          transitionDuration: const Duration(milliseconds: 350),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Could not initialize AI models: $e';
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final str = AppServicesScope.of(context).settings.strings;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: CupertinoPageScaffold(
        child: WaveBackground(
          splashMode: true,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Spacer(flex: 3),
                    ScaleTransition(
                      scale: Tween<double>(begin: 0.96, end: 1.04).animate(
                        CurvedAnimation(
                          parent: _pulseController,
                          curve: Curves.easeInOut,
                        ),
                      ),
                      child: const SmileyCameraLogo(size: 146),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      str.t('splash_title'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 31,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      str.t('splash_subtitle'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.navyMuted,
                      ),
                    ),
                    const Spacer(flex: 3),
                    if (_errorText == null) ...<Widget>[
                      const BlueArcSpinner(
                        size: 42,
                        color: CupertinoColors.white,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        str.t(_statusKey),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: CupertinoColors.white.withValues(alpha: 0.88),
                        ),
                      ),
                    ] else ...<Widget>[
                      Text(
                        _errorText!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 12),
                      CupertinoButton(
                        color: CupertinoColors.white,
                        borderRadius: BorderRadius.circular(28),
                        onPressed: _bootstrap,
                        child: Text(
                          str.t('retry'),
                          style: const TextStyle(
                            color: AppTheme.electricBlue,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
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
