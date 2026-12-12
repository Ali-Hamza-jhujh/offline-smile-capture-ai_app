import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/app_theme.dart';
import '../services/app_services.dart';
import '../widgets/glass_picker_dialog.dart';
import '../widgets/glass_surface.dart';
import '../widgets/smiley_camera_logo.dart';
import '../widgets/wave_background.dart';
import 'camera_screen.dart';

/// Screen 2: Home Screen (Cupertino)
/// Matches the exact client mockup layout: top mini-logo + title + bell button,
/// centered hero camera with soft aura, Smile Detection AI pill, Open Camera
/// CTA, My Gallery + Settings cards with glossy PNG icons, and Smile More footer.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenGallery,
    required this.onOpenSettings,
  });

  final VoidCallback onOpenGallery;
  final VoidCallback onOpenSettings;

  Future<void> _openCamera(BuildContext context) async {
    var status = await Permission.camera.status;
    if (!context.mounted) return;

    if (!status.isGranted && !status.isPermanentlyDenied) {
      status = await Permission.camera.request();
      if (!context.mounted) return;
    }

    if (status.isGranted) {
      await Navigator.of(context, rootNavigator: true).push(
        CupertinoPageRoute<void>(
          builder: (_) => const CameraScreen(),
        ),
      );
      return;
    }

    if (status.isPermanentlyDenied) {
      final str = AppServicesScope.of(context).settings.strings;
      final openSettings = await showGlassConfirmDialog(
        context: context,
        title: str.t('cam_perm_title'),
        message: str.t('cam_perm_body'),
        icon: CupertinoIcons.camera_fill,
        accentColor: AppTheme.electricBlue,
        confirmLabel: str.t('settings'),
        cancelLabel: str.t('not_now'),
      );
      if (openSettings == true) {
        await openAppSettings();
      }
    }
  }

  Future<void> _showAnalyticsPopup(BuildContext context) async {
    final photos = AppServicesScope.of(context).storage.photos;
    final total = photos.length;
    final autoCount = photos.where((p) => p.autoCaptured).length;
    final favCount = photos.where((p) => p.isFavorite).length;
    final avgHappy = total == 0
        ? 0
        : ((photos.fold<double>(0.0, (s, p) => s + p.happyScore) / total) * 100)
              .round();
    final bestHappy = total == 0
        ? 0
        : (photos
                  .map((p) => p.happyScore)
                  .reduce((a, b) => a > b ? a : b) *
              100)
              .round();

    final now = DateTime.now();
    final dailyCounts = List<int>.filled(7, 0);
    for (final p in photos) {
      final daysAgo = DateTime(now.year, now.month, now.day)
          .difference(
            DateTime(p.capturedAt.year, p.capturedAt.month, p.capturedAt.day),
          )
          .inDays;
      if (daysAgo >= 0 && daysAgo < 7) {
        dailyCounts[6 - daysAgo]++;
      }
    }
    final maxDaily = dailyCounts.reduce((a, b) => a > b ? a : b);

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Smile Analytics',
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
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xEBFAFAFC),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: CupertinoColors.white.withValues(
                              alpha: 0.85,
                            ),
                            width: 0.8,
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: CupertinoColors.black.withValues(
                                alpha: 0.18,
                              ),
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  const Icon(
                                    CupertinoIcons.chart_bar_fill,
                                    color: AppTheme.electricBlue,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    AppServicesScope.of(context)
                                        .settings
                                        .strings
                                        .t('smile_analytics'),
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.navy,
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              height: 0.5,
                              color: const Color(0x2E3C3C43),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      _StatChip(
                                        label: AppServicesScope.of(context)
                                            .settings
                                            .strings
                                            .t('total_smiles'),
                                        value: '$total',
                                        color: AppTheme.electricBlue,
                                      ),
                                      const SizedBox(width: 8),
                                      _StatChip(
                                        label: AppServicesScope.of(context)
                                            .settings
                                            .strings
                                            .t('avg_happy'),
                                        value: '$avgHappy%',
                                        color: AppTheme.smileGreen,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: <Widget>[
                                      _StatChip(
                                        label: AppServicesScope.of(context)
                                            .settings
                                            .strings
                                            .t('best_score'),
                                        value: '$bestHappy%',
                                        color: const Color(0xFF0EA5E9),
                                      ),
                                      const SizedBox(width: 8),
                                      _StatChip(
                                        label: AppServicesScope.of(context)
                                            .settings
                                            .strings
                                            .t('auto_favs'),
                                        value: '$autoCount / $favCount',
                                        color: AppTheme.navy,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Text(
                                      AppServicesScope.of(context)
                                          .settings
                                          .strings
                                          .t('last_7_days'),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.navyMuted,
                                        decoration: TextDecoration.none,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    height: 64,
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: List<Widget>.generate(7, (i) {
                                        final count = dailyCounts[i];
                                        final frac = maxDaily == 0
                                            ? 0.08
                                            : (count / maxDaily).clamp(
                                                0.08,
                                                1.0,
                                              );
                                        return Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.end,
                                              children: <Widget>[
                                                Flexible(
                                                  child: FractionallySizedBox(
                                                    heightFactor: frac,
                                                    child: Container(
                                                      decoration: BoxDecoration(
                                                        color: count > 0
                                                            ? AppTheme
                                                                  .electricBlue
                                                            : AppTheme
                                                                  .skyBorder,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              6,
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '$count',
                                                  style: const TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppTheme.navyMuted,
                                                    decoration:
                                                        TextDecoration.none,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              height: 0.5,
                              color: const Color(0x2E3C3C43),
                            ),
                            CupertinoButton(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              minimumSize: const Size(double.infinity, 46),
                              borderRadius: BorderRadius.zero,
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: Text(
                                AppServicesScope.of(context)
                                    .settings
                                    .strings
                                    .t('done'),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.electricBlue,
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
            ),
          ),
        );
      },
    );
  }

  IconData _notifIcon(String type) {
    switch (type) {
      case 'ai':
        return CupertinoIcons.checkmark_shield_fill;
      case 'capture':
        return CupertinoIcons.camera_fill;
      case 'gallery':
        return CupertinoIcons.photo_fill;
      default:
        return CupertinoIcons.bell_fill;
    }
  }

  Color _notifColor(String type) {
    switch (type) {
      case 'ai':
        return AppTheme.smileGreen;
      case 'capture':
        return AppTheme.electricBlue;
      case 'gallery':
        return const Color(0xFF0EA5E9);
      default:
        return AppTheme.electricBlue;
    }
  }

  String _formatNotifTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${dt.month}/${dt.day}';
  }

  Future<void> _showNotificationsSheet(BuildContext context) async {
    final services = AppServicesScope.of(context);
    final notifService = services.notifications;
    notifService.requestOsPermission();

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Notifications',
      barrierColor: CupertinoColors.black.withValues(alpha: 0.34),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => const SizedBox.shrink(),
      transitionBuilder: (ctx, animation, _, _) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeIn,
        );
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 1.07, end: 1.0).animate(curved),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 40,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 340,
                    maxHeight: MediaQuery.sizeOf(ctx).height * 0.72,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                      child: AnimatedBuilder(
                        animation: notifService,
                        builder: (ctx, _) {
                          final items = notifService.items;
                          return Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: const Color(0xEBFAFAFC),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: CupertinoColors.white.withValues(
                                  alpha: 0.80,
                                ),
                                width: 0.8,
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: CupertinoColors.black.withValues(
                                    alpha: 0.18,
                                  ),
                                  blurRadius: 30,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    16,
                                    16,
                                    12,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      const Icon(
                                        CupertinoIcons.bell_fill,
                                        color: AppTheme.electricBlue,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          AppServicesScope.of(context)
                                              .settings
                                              .strings
                                              .t('notifications'),
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.navy,
                                            decoration: TextDecoration.none,
                                          ),
                                        ),
                                      ),
                                      if (items.isNotEmpty)
                                        CupertinoButton(
                                          padding: EdgeInsets.zero,
                                          minimumSize: Size.zero,
                                          onPressed: notifService.clearAll,
                                          child: Text(
                                            AppServicesScope.of(context)
                                                .settings
                                                .strings
                                                .t('clear'),
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.electricBlue,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Container(
                                  height: 0.5,
                                  color: const Color(0x2E3C3C43),
                                ),
                                if (items.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 34,
                                      horizontal: 16,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        const Icon(
                                          CupertinoIcons.bell_slash,
                                          color: Color(0xFF8E8E93),
                                          size: 30,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          AppServicesScope.of(context)
                                              .settings
                                              .strings
                                              .t('no_notifications'),
                                          style: const TextStyle(
                                            color: Color(0xFF8E8E93),
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            decoration: TextDecoration.none,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  Flexible(
                                    child: ListView.separated(
                                      shrinkWrap: true,
                                      physics: const BouncingScrollPhysics(),
                                      padding: EdgeInsets.zero,
                                      itemCount: items.length,
                                      separatorBuilder: (_, _) => Container(
                                        height: 0.5,
                                        margin: const EdgeInsets.only(left: 50),
                                        color: const Color(0x2E3C3C43),
                                      ),
                                      itemBuilder: (_, idx) {
                                        final n = items[idx];
                                        return _NotifRow(
                                          icon: _notifIcon(n.type),
                                          color: _notifColor(n.type),
                                          title: n.title,
                                          timeLabel: _formatNotifTime(
                                            n.timestamp,
                                          ),
                                          subtitle: n.subtitle,
                                          unread: !n.isRead,
                                          onTap: () async {
                                            Navigator.of(ctx).pop();
                                            await notifService.markAllRead();
                                            if (!context.mounted) return;
                                            if (n.type == 'capture' ||
                                                n.type == 'gallery') {
                                              onOpenGallery();
                                            } else if (n.type == 'ai') {
                                              await _openCamera(context);
                                            } else {
                                              onOpenSettings();
                                            }
                                          },
                                        );
                                      },
                                    ),
                                  ),
                                Container(
                                  height: 0.5,
                                  color: const Color(0x2E3C3C43),
                                ),
                                CupertinoButton(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  minimumSize: const Size(double.infinity, 46),
                                  borderRadius: BorderRadius.zero,
                                  onPressed: () {
                                    notifService.markAllRead();
                                    Navigator.of(ctx).pop();
                                  },
                                  child: Text(
                                    AppServicesScope.of(context)
                                        .settings
                                        .strings
                                        .t('done'),
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.electricBlue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    await notifService.markAllRead();
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServicesScope.of(context);
    final storage = services.storage;
    final settingsService = services.settings;

    return AnimatedBuilder(
      animation: settingsService,
      builder: (context, _) {
        final str = settingsService.settings.strings;
        return CupertinoPageScaffold(
      child: WaveBackground(
        homeMode: true,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Column(
              children: <Widget>[
                // Top Header Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Image.asset(
                      'assets/icon/glossy_camera_icon.png',
                      width: 52,
                      height: 44,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            str.t('home_title'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.navy,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            str.t('home_subtitle'),
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.25,
                              color: Color(0xFF3E5B99),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          CustomPaint(
                            size: const Size(116, 6),
                            painter: _CurvedAccentPainter(),
                          ),
                        ],
                      ),
                    ),
                    AnimatedBuilder(
                      animation: services.notifications,
                      builder: (context, _) {
                        final unread = services.notifications.unreadCount;
                        return SpringTapScale(
                          onTap: () => _showNotificationsSheet(context),
                          child: GlassSurface(
                            borderRadius: 24,
                            blurSigma: 16,
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: <Widget>[
                                  const Icon(
                                    CupertinoIcons.bell_fill,
                                    color: AppTheme.electricBlue,
                                    size: 23,
                                  ),
                                  if (unread > 0)
                                    Positioned(
                                      top: 5,
                                      right: 5,
                                      child: Container(
                                        constraints: const BoxConstraints(
                                          minWidth: 18,
                                          minHeight: 18,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFF3B30),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: CupertinoColors.white,
                                            width: 1.5,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          unread > 9 ? '9+' : '$unread',
                                          style: const TextStyle(
                                            color: CupertinoColors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            height: 1.1,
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
                    ),
                  ],
                ),

                const Spacer(flex: 2),

                // Centered Hero Camera Illustration with soft aura
                Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    Container(
                      width: 210,
                      height: 210,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: <Color>[
                            const Color(0xFF93C5FD).withValues(alpha: 0.28),
                            const Color(0xFFDBEAFE).withValues(alpha: 0.04),
                          ],
                        ),
                      ),
                    ),
                    const SmileyCameraLogo(
                      size: 160,
                      showHeartDoodle: true,
                    ),
                  ],
                ),

                const Spacer(flex: 2),

                // Smile Detection AI Info Card (tap for Smile Analytics)
                SpringTapScale(
                  onTap: () => _showAnalyticsPopup(context),
                  child: GlassSurface(
                    borderRadius: 22,
                    blurSigma: 18,
                    tintColor: const Color(0xFFEAF2FF),
                    borderColor: CupertinoColors.white.withValues(alpha: 0.90),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: AppTheme.electricBlue.withValues(alpha: 0.09),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          CupertinoIcons.smiley,
                          color: AppTheme.electricBlue,
                          size: 24,
                        ),
                        Container(
                          width: 1,
                          height: 28,
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          color: AppTheme.skyBorder,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                str.t('ai_title'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.navy,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                str.t('ai_subtitle'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.navyMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8FBF0),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                CupertinoIcons.checkmark_shield_fill,
                                color: AppTheme.smileGreen,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                str.t('secure_badge'),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF15803D),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Primary CTA: Open Camera
                SpringTapScale(
                  onTap: () => _openCamera(context),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          Color(0xFF3FA0FF),
                          AppTheme.electricBlue,
                          Color(0xFF0A4AD8),
                        ],
                      ),
                      border: Border.all(
                        color: CupertinoColors.white.withValues(alpha: 0.35),
                        width: 1.0,
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: AppTheme.electricBlue.withValues(alpha: 0.36),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          CupertinoIcons.camera_fill,
                          color: CupertinoColors.white,
                          size: 23,
                        ),
                        Container(
                          width: 1,
                          height: 22,
                          margin: const EdgeInsets.symmetric(horizontal: 14),
                          color: CupertinoColors.white.withValues(alpha: 0.45),
                        ),
                        Expanded(
                          child: Text(
                            str.t('open_camera'),
                            style: const TextStyle(
                              color: CupertinoColors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Icon(
                          CupertinoIcons.chevron_forward,
                          color: CupertinoColors.white,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Bottom 2-Column Action Cards
                Row(
                  children: <Widget>[
                    Expanded(
                      child: AnimatedBuilder(
                        animation: storage,
                        builder: (context, _) {
                          final count = storage.photos.length;
                          return _ActionTileCard(
                            assetPath: 'assets/icon/gallery_icon.png',
                            title: str.t('my_gallery'),
                            subtitle: count == 0
                                ? str.t('view_photos')
                                : '$count ${count == 1 ? "photo" : "photos"}',
                            onTap: onOpenGallery,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ActionTileCard(
                        assetPath: 'assets/icon/gear_icon.png',
                        title: str.t('settings'),
                        subtitle: str.t('customize_app'),
                        onTap: onOpenSettings,
                      ),
                    ),
                  ],
                ),

                const Spacer(flex: 2),

                // Smile More footer inside the bottom blue wave
                Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.paddingOf(context).bottom + 16,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        'Smile More ',
                        style: TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          fontStyle: FontStyle.italic,
                          letterSpacing: 0.2,
                        ),
                      ),
                      Icon(
                        CupertinoIcons.heart,
                        color: CupertinoColors.white,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
        );
      },
    );
  }
}

class _ActionTileCard extends StatelessWidget {
  const _ActionTileCard({
    required this.assetPath,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String assetPath;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SpringTapScale(
      onTap: onTap,
      child: GlassSurface(
        borderRadius: 20,
        blurSigma: 18,
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        borderColor: CupertinoColors.white.withValues(alpha: 0.90),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppTheme.navy.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Image.asset(
              assetPath,
              width: 44,
              height: 44,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.navyMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: AppTheme.skySurface,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.chevron_forward,
                    color: AppTheme.electricBlue,
                    size: 13,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NotifRow extends StatelessWidget {
  const _NotifRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.timeLabel,
    required this.subtitle,
    required this.unread,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String timeLabel;
  final String subtitle;
  final bool unread;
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
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      if (unread)
                        Container(
                          width: 7,
                          height: 7,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: const BoxDecoration(
                            color: AppTheme.electricBlue,
                            shape: BoxShape.circle,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        timeLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF8E8E93),
                          fontWeight: FontWeight.w500,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.navyMuted,
                      fontWeight: FontWeight.w400,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              CupertinoIcons.chevron_forward,
              color: Color(0xFFC7C7CC),
              size: 15,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.skySurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.skyBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: color,
                decoration: TextDecoration.none,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.navyMuted,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurvedAccentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: <Color>[
          AppTheme.electricBlueLight.withValues(alpha: 0.85),
          AppTheme.electricBlueLight.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);

    final path = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(size.width * 0.45, 0, size.width, size.height * 0.6);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
