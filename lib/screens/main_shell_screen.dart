import 'dart:async';
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../services/app_services.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/smiley_camera_logo.dart';
import 'gallery_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({
    super.key,
    this.initialTab = AppTab.home,
  });

  final AppTab initialTab;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late AppTab _currentTab;
  DateTime? _lastBackTap;
  bool _showBackHint = false;
  Timer? _hintTimer;
  bool _exitDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _currentTab = widget.initialTab;
  }

  void _switchTab(AppTab tab) {
    if (_currentTab == tab) return;
    setState(() => _currentTab = tab);
  }

  Future<void> _handleBackPress() async {
    // Single tap on Gallery or Settings returns smoothly to Home
    if (_currentTab != AppTab.home) {
      _switchTab(AppTab.home);
      return;
    }

    final now = DateTime.now();
    final isDoubleTap = _lastBackTap != null &&
        now.difference(_lastBackTap!).inMilliseconds <= 2000;

    if (!isDoubleTap) {
      _lastBackTap = now;
      _hintTimer?.cancel();
      setState(() => _showBackHint = true);
      _hintTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) setState(() => _showBackHint = false);
      });
      return;
    }

    _lastBackTap = null;
    _hintTimer?.cancel();
    if (mounted) setState(() => _showBackHint = false);

    if (_exitDialogOpen || !mounted) return;
    _exitDialogOpen = true;
    await _showExitConfirmation();
    _exitDialogOpen = false;
  }

  Future<void> _showExitConfirmation() async {
    final str = AppServicesScope.of(context).settings.settings.strings;
    final shouldExit = await showCupertinoDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                decoration: BoxDecoration(
                  color: CupertinoColors.white.withValues(alpha: 0.94),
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
                    const SmileyCameraLogo(size: 74),
                    const SizedBox(height: 14),
                    Text(
                      str.t('exit_title'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      str.t('exit_body'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.navyMuted,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: GestureDetector(
                            onTap: () => Navigator.of(ctx).pop(false),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              decoration: BoxDecoration(
                                color: AppTheme.skySurface,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: AppTheme.skyBorder),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                str.t('no'),
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.navy,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => Navigator.of(ctx).pop(true),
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
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: AppTheme.electricBlue
                                        .withValues(alpha: 0.30),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                str.t('yes'),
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
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (shouldExit == true) {
      await SystemNavigator.pop();
    }
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsService = AppServicesScope.of(context).settings;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackPress();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: CupertinoPageScaffold(
          child: Stack(
            children: <Widget>[
              IndexedStack(
                index: _currentTab.index,
                children: <Widget>[
                  _SmoothTabPane(
                    active: _currentTab == AppTab.home,
                    child: HomeScreen(
                      onOpenGallery: () => _switchTab(AppTab.gallery),
                      onOpenSettings: () => _switchTab(AppTab.settings),
                    ),
                  ),
                  _SmoothTabPane(
                    active: _currentTab == AppTab.gallery,
                    child: GalleryScreen(
                      onStartCamera: () => _switchTab(AppTab.home),
                    ),
                  ),
                  _SmoothTabPane(
                    active: _currentTab == AppTab.settings,
                    child: const SettingsScreen(),
                  ),
                ],
              ),
              if (_currentTab != AppTab.home)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: AppBottomNav(
                    currentTab: _currentTab,
                    onSelect: _switchTab,
                  ),
                ),
              if (_showBackHint)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 34,
                  child: IgnorePointer(
                    child: Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.navy.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: AnimatedBuilder(
                              animation: settingsService,
                              builder: (_, _) => Text(
                                settingsService.settings.strings
                                    .t('press_back_again'),
                                style: const TextStyle(
                                  color: CupertinoColors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                          ),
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
  }
}

class _SmoothTabPane extends StatelessWidget {
  const _SmoothTabPane({
    required this.active,
    required this.child,
  });

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: active ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: AnimatedScale(
        scale: active ? 1.0 : 0.985,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: child,
      ),
    );
  }
}
