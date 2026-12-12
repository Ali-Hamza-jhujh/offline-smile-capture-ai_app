import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../core/smile_constants.dart';
import '../models/app_settings.dart';
import '../models/smile_detection_result.dart';
import '../services/app_services.dart';
import '../services/smile_ai_service.dart';
import '../widgets/face_overlay_painter.dart';
import '../widgets/smile_status_pill.dart';
import 'gallery_screen.dart';
import 'photo_preview_screen.dart';
import 'settings_screen.dart';

/// Screen 3: Full-Screen Live Smile Detection Camera (Cupertino)
/// Edge-to-edge camera preview with translucent floating controls matching
/// native mobile camera UX and the target mockup.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  CameraController? _controller;
  List<CameraDescription> _cameras = <CameraDescription>[];
  int _selectedCameraIndex = 0;
  late final AnimationController _introGlowController;

  bool _isInitializing = true;
  bool _isCapturing = false;
  bool _showFlashOverlay = false;
  String? _cameraError;

  double _minZoom = 1.0;
  double _maxZoom = 1.0;
  double _currentZoom = 1.0;
  double _basePinchZoom = 1.0;
  double _lastSentZoom = 1.0;
  DateTime _lastZoomSentAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _zoomUpdateInFlight = false;

  double _minExposure = -2.0;
  double _maxExposure = 2.0;
  double _currentExposure = 0.0;
  Offset? _focusUiPosition;
  bool _showFocusUi = false;
  Timer? _focusHideTimer;
  int _lastTickHold = 0;

  CameraAspectRatioOption _aspectRatio = CameraAspectRatioOption.ratio4x3;
  FlashModeOption _flashMode = FlashModeOption.auto;

  FrameAnalysisResult? _latestResult;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _introGlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final settings = AppServicesScope.of(context).settings.settings;
      _aspectRatio = settings.aspectRatio;
      _flashMode = settings.flashMode;
      _currentZoom = settings.defaultZoom;
      _initCameras();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_controller != null) {
        _disposeController();
      }
    } else if (state == AppLifecycleState.resumed && mounted) {
      if (_cameras.isNotEmpty && _controller == null && !_isCapturing) {
        _startCamera(_cameras[_selectedCameraIndex]);
      }
    }
  }

  Future<void> _initCameras() async {
    try {
      _cameras = await AppServicesScope.of(context).getCameras();
      if (_cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isInitializing = false;
          _cameraError = 'No camera detected on this device.';
        });
        return;
      }

      final frontIdx = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
      );
      _selectedCameraIndex = frontIdx != -1 ? frontIdx : 0;
      await _startCamera(_cameras[_selectedCameraIndex]);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _cameraError = 'Failed to access camera: $e';
      });
    }
  }

  Future<void> _startCamera(CameraDescription description) async {
    if (!mounted) return;
    setState(() {
      _isInitializing = true;
      _cameraError = null;
      _latestResult = null;
    });

    await _disposeController();
    if (!mounted) return;
    final services = AppServicesScope.of(context);
    services.ai.resetTracking();

    final controller = CameraController(
      description,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: Platform.isIOS
          ? ImageFormatGroup.bgra8888
          : ImageFormatGroup.yuv420,
    );

    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted || _controller != controller) {
        try {
          await controller.dispose();
        } catch (_) {}
        return;
      }

      // Reveal the live camera preview immediately without waiting on
      // zoom/exposure/flash/stream configuration (iPhone-like instant open).
      setState(() => _isInitializing = false);
      _introGlowController.forward(from: 0.0);

      try {
        _minZoom = await controller.getMinZoomLevel();
        _maxZoom = await controller.getMaxZoomLevel();
        _currentZoom = _currentZoom.clamp(_minZoom, _maxZoom);
        await controller.setZoomLevel(_currentZoom);
      } catch (_) {
        _minZoom = 1.0;
        _maxZoom = 1.0;
        _currentZoom = 1.0;
      }
      if (!mounted || _controller != controller) return;
      try {
        _minExposure = await controller.getMinExposureOffset();
        _maxExposure = await controller.getMaxExposureOffset();
        _currentExposure = 0.0.clamp(_minExposure, _maxExposure);
      } catch (_) {}
      await _applyFlashMode(_flashMode);
      if (!mounted || _controller != controller) return;
      await _startImageStream();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _cameraError = 'Could not initialize camera: $e';
      });
    }
  }

  Future<void> _startImageStream() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        controller.value.isStreamingImages) {
      return;
    }

    await controller.startImageStream((CameraImage image) {
      _onCameraFrame(image);
    });
  }

  Future<void> _stopImageStream() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        !controller.value.isStreamingImages) {
      return;
    }
    try {
      await controller.stopImageStream();
    } catch (_) {}
  }

  Future<void> _disposeController({bool updateState = true}) async {
    final controller = _controller;
    _controller = null;
    if (updateState && mounted) {
      setState(() {
        _isInitializing = true;
        _latestResult = null;
      });
    }
    if (controller != null) {
      if (controller.value.isStreamingImages) {
        try {
          await controller.stopImageStream();
        } catch (_) {}
      }
      try {
        await controller.dispose();
      } catch (_) {}
    }
  }

  Future<void> _onCameraFrame(CameraImage image) async {
    if (!mounted || _isCapturing) return;
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    final services = AppServicesScope.of(context);
    final settings = services.settings.settings;
    final desc = controller.description;
    final isFront = desc.lensDirection == CameraLensDirection.front;

    final result = await services.ai.processCameraImage(
      cameraImage: image,
      sensorOrientation: desc.sensorOrientation,
      isFrontCamera: isFront,
      settings: settings,
    );

    if (!mounted || result == null) return;
    setState(() => _latestResult = result);

    if (settings.soundAndVibration &&
        settings.autoCapture &&
        result.decision.isGenuine &&
        !result.inCooldown) {
      if (result.holdCount > _lastTickHold &&
          result.holdCount < result.requiredFrames &&
          result.holdCount % 3 == 0) {
        HapticFeedback.selectionClick();
        SystemSound.play(SystemSoundType.click);
      }
      _lastTickHold = result.holdCount;
    } else {
      _lastTickHold = 0;
    }

    if (settings.autoCapture &&
        result.decision.isGenuine &&
        !result.inCooldown &&
        result.holdCount >= result.requiredFrames &&
        !_isCapturing) {
      final snapshot = services.ai.captureFrameSnapshot(
        image,
        sensorOrientation: desc.sensorOrientation,
        isFrontCamera: isFront,
      );
      await _capturePhoto(
        autoCaptured: true,
        fallbackSnapshot: snapshot,
        fallbackResult: result,
      );
    }
  }

  Future<void> _capturePhoto({
    required bool autoCaptured,
    CameraFrameSnapshot? fallbackSnapshot,
    FrameAnalysisResult? fallbackResult,
  }) async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _isCapturing) {
      return;
    }

    final services = AppServicesScope.of(context);
    final settings = services.settings.settings;

    setState(() => _isCapturing = true);

    try {
      await _stopImageStream();
      var xFile = await controller.takePicture();

      final firstEval = await services.ai.analyzeImageFile(
        xFile.path,
        minHappyProb: settings.minHappyProb,
      );

      var chosenEval = firstEval;
      if (autoCaptured && settings.bestShotMode) {
        await Future<void>.delayed(const Duration(milliseconds: 90));
        final secondFile = await controller.takePicture();
        final secondEval = await services.ai.analyzeImageFile(
          secondFile.path,
          minHappyProb: settings.minHappyProb,
        );
        final firstScore = firstEval.face != null && firstEval.decision.isGenuine
            ? firstEval.decision.happyProb
            : -1.0;
        final secondScore =
            secondEval.face != null && secondEval.decision.isGenuine
            ? secondEval.decision.happyProb
            : -1.0;
        if (secondEval.decision.isGenuine && secondScore > firstScore) {
          try {
            await File(xFile.path).delete();
          } catch (_) {}
          xFile = secondFile;
          chosenEval = secondEval;
        } else {
          try {
            await File(secondFile.path).delete();
          } catch (_) {}
        }
      }

      var capturePath = xFile.path;

      // If the user stopped smiling during CameraX's takePicture() delay,
      // fall back to the verified smiling frame that triggered auto-capture.
      if (autoCaptured && !chosenEval.decision.isGenuine) {
        final fallbackPath = await services.ai.encodeSnapshotToTempJpeg(
          fallbackSnapshot,
        );
        try {
          await File(xFile.path).delete();
        } catch (_) {}
        if (fallbackPath != null && fallbackResult != null) {
          capturePath = fallbackPath;
          chosenEval = (
            face: fallbackResult.face,
            decision: fallbackResult.decision,
          );
        } else {
          services.ai.resetTracking();
          return;
        }
      }

      if (mounted) {
        setState(() => _showFlashOverlay = true);
        if (settings.soundAndVibration) {
          HapticFeedback.mediumImpact();
          SystemSound.play(SystemSoundType.click);
        }
        Future<void>.delayed(const Duration(milliseconds: 160), () {
          if (mounted) {
            setState(() => _showFlashOverlay = false);
          }
        });
      }

      final double happyScore =
          chosenEval.face != null ? chosenEval.decision.happyProb : 0.0;
      final double happyEma =
          chosenEval.face != null ? chosenEval.decision.happyEma : 0.0;
      final String topExpr =
          chosenEval.face != null ? chosenEval.decision.topExpression : 'neutral';
      final double mouthRatio =
          chosenEval.face != null ? chosenEval.face!.mouthWidthRatio : 0.0;

      final savedPhoto = await services.storage.saveCapture(
        sourcePath: capturePath,
        happyScore: happyScore,
        happyEma: happyEma,
        topExpression: topExpr,
        mouthWidthRatio: mouthRatio,
        autoCaptured: autoCaptured,
      );

      services.ai.markCaptured();
      await services.notifications.notifyCapture(
        happyPercent: (happyScore * 100).round().clamp(0, 100),
        autoCaptured: autoCaptured,
      );

      if (!mounted) return;
      final retake = await Navigator.of(context).push<bool>(
        CupertinoPageRoute<bool>(
          builder: (_) => PhotoPreviewScreen(photo: savedPhoto),
        ),
      );

      if (retake == true && mounted) {
        await services.storage.deletePhoto(savedPhoto);
      }
    } catch (e) {
      if (mounted) {
        _showErrorAlert(
          AppServicesScope.of(context).settings.strings.t('capture_failed'),
          '$e',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCapturing = false);
        await _startImageStream();
      }
    }
  }

  void _showErrorAlert(String title, String message) {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <CupertinoDialogAction>[
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(AppServicesScope.of(context).settings.strings.t('ok')),
          ),
        ],
      ),
    );
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isInitializing) return;
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    await _startCamera(_cameras[_selectedCameraIndex]);
  }

  Future<void> _setZoom(double target, {bool force = false}) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final clamped = target.clamp(_minZoom, _maxZoom);
    if (mounted && (_currentZoom - clamped).abs() > 0.005) {
      setState(() => _currentZoom = clamped);
    }

    final now = DateTime.now();
    if (!force) {
      if (_zoomUpdateInFlight) return;
      if ((clamped - _lastSentZoom).abs() < 0.03 &&
          now.difference(_lastZoomSentAt).inMilliseconds < 40) {
        return;
      }
    }

    _zoomUpdateInFlight = true;
    _lastSentZoom = clamped;
    _lastZoomSentAt = now;
    try {
      await controller.setZoomLevel(clamped);
    } catch (_) {
    } finally {
      _zoomUpdateInFlight = false;
    }
  }

  Future<void> _cycleFlashMode() async {
    const values = FlashModeOption.values;
    final next = values[(_flashMode.index + 1) % values.length];
    await _applyFlashMode(next);
  }

  Future<void> _applyFlashMode(FlashModeOption mode) async {
    final controller = _controller;
    setState(() => _flashMode = mode);
    if (controller == null || !controller.value.isInitialized) return;
    try {
      await controller.setFlashMode(mode.cameraFlashMode);
    } catch (_) {}
  }

  void _cycleAspectRatio() {
    const values = CameraAspectRatioOption.values;
    final next = values[(_aspectRatio.index + 1) % values.length];
    setState(() => _aspectRatio = next);
  }

  IconData _flashIcon(FlashModeOption mode) {
    switch (mode) {
      case FlashModeOption.off:
        return CupertinoIcons.bolt_slash_fill;
      case FlashModeOption.auto:
        return CupertinoIcons.bolt_badge_a_fill;
      case FlashModeOption.on:
        return CupertinoIcons.bolt_fill;
      case FlashModeOption.torch:
        return CupertinoIcons.lightbulb_fill;
    }
  }

  Future<void> _onTapToFocus(TapUpDetails details, Size boxSize) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (boxSize.width <= 0 || boxSize.height <= 0) return;

    final local = details.localPosition;
    final norm = Offset(
      (local.dx / boxSize.width).clamp(0.0, 1.0),
      (local.dy / boxSize.height).clamp(0.0, 1.0),
    );

    HapticFeedback.selectionClick();
    _focusHideTimer?.cancel();
    setState(() {
      _focusUiPosition = local;
      _showFocusUi = true;
    });
    _focusHideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showFocusUi = false);
    });

    try {
      await controller.setFocusPoint(norm);
    } catch (_) {}
    try {
      await controller.setExposurePoint(norm);
    } catch (_) {}
  }

  Future<void> _setExposureOffset(double value) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final clamped = value.clamp(_minExposure, _maxExposure);
    setState(() => _currentExposure = clamped);
    _focusHideTimer?.cancel();
    _focusHideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showFocusUi = false);
    });
    try {
      await controller.setExposureOffset(clamped);
    } catch (_) {}
  }

  @override
  void dispose() {
    _focusHideTimer?.cancel();
    _introGlowController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _disposeController(updateState: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServicesScope.of(context);
    final settings = services.settings.settings;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: CupertinoPageScaffold(
        backgroundColor: CupertinoColors.black,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            // Full-screen edge-to-edge camera preview + face overlay
            _buildFullScreenCamera(),

            // Top dark gradient scrim for crisp control contrast
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 155,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        CupertinoColors.black.withValues(alpha: 0.72),
                        CupertinoColors.black.withValues(alpha: 0.30),
                        CupertinoColors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Bottom dark gradient scrim for zoom + shutter bar
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 220,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: <Color>[
                        CupertinoColors.black.withValues(alpha: 0.85),
                        CupertinoColors.black.withValues(alpha: 0.45),
                        CupertinoColors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // White capture flash overlay
            if (_showFlashOverlay)
              IgnorePointer(
                child: Container(
                  color: CupertinoColors.white.withValues(alpha: 0.35),
                ),
              ),

            // Foreground HUD & controls
            SafeArea(
              child: Column(
                children: <Widget>[
                  _buildTopToolbar(),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SmileStatusPill(
                      result: _latestResult,
                      autoCaptureEnabled: settings.autoCapture,
                    ),
                  ),
                  if (settings.showAiHud) ...<Widget>[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _LiveAiHudPanel(
                          result: _latestResult,
                          minHappyProb: settings.minHappyProb,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  _buildZoomBar(),
                  const SizedBox(height: 14),
                  _buildBottomToolbar(services),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullScreenCamera() {
    if (_cameraError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                CupertinoIcons.video_camera_solid,
                color: CupertinoColors.systemGrey,
                size: 52,
              ),
              const SizedBox(height: 12),
              Text(
                _cameraError!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: CupertinoColors.systemGrey2,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 16),
              CupertinoButton.filled(
                onPressed: _initCameras,
                child: Text(
                  AppServicesScope.of(context).settings.strings.t(
                    'retry_camera',
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final controller = _controller;
    if (_isInitializing ||
        controller == null ||
        !controller.value.isInitialized) {
      return const ColoredBox(color: CupertinoColors.black);
    }

    final previewSize = controller.value.previewSize;
    final previewAspect = previewSize != null
        ? previewSize.height / previewSize.width
        : 3 / 4;

    final Widget previewLayer = LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          onTapUp: (details) => _onTapToFocus(details, constraints.biggest),
          onScaleStart: (_) => _basePinchZoom = _currentZoom,
          onScaleUpdate: (details) => _setZoom(_basePinchZoom * details.scale),
          onScaleEnd: (_) => _setZoom(_currentZoom, force: true),
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: 1000,
                    height: 1000 / previewAspect,
                    child: CameraPreview(
                      controller,
                      key: ValueKey<int>(controller.cameraId),
                    ),
                  ),
                ),
                CustomPaint(
                  painter: FaceOverlayPainter(result: _latestResult),
                ),
                if (_showFocusUi && _focusUiPosition != null)
                  Positioned(
                    left: (_focusUiPosition!.dx - 34)
                        .clamp(8.0, math.max(8.0, constraints.maxWidth - 76)),
                    top: (_focusUiPosition!.dy - 34)
                        .clamp(8.0, math.max(8.0, constraints.maxHeight - 76)),
                    child: IgnorePointer(
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey<Offset>(_focusUiPosition!),
                        tween: Tween<double>(begin: 1.25, end: 1.0),
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        builder: (_, scale, child) => Transform.scale(
                          scale: scale,
                          child: child,
                        ),
                        child: Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFFFD60A),
                              width: 1.8,
                            ),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: const Color(0xFFFFD60A)
                                    .withValues(alpha: 0.35),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Icon(
                              CupertinoIcons.sun_max_fill,
                              color: Color(0xFFFFD60A),
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (_showFocusUi && _maxExposure > _minExposure)
                  Positioned(
                    right: 14,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  CupertinoColors.black.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: CupertinoColors.white
                                    .withValues(alpha: 0.20),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                const Icon(
                                  CupertinoIcons.sun_max_fill,
                                  color: Color(0xFFFFD60A),
                                  size: 16,
                                ),
                                const SizedBox(height: 6),
                                SizedBox(
                                  height: 150,
                                  child: RotatedBox(
                                    quarterTurns: 3,
                                    child: CupertinoSlider(
                                      value: _currentExposure,
                                      min: _minExposure,
                                      max: _maxExposure,
                                      activeColor: const Color(0xFFFFD60A),
                                      onChanged: _setExposureOffset,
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
              ],
            ),
          ),
        );
      },
    );

    final Widget smoothPreview = TweenAnimationBuilder<double>(
      key: ValueKey<int>(controller.cameraId),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
      child: previewLayer,
    );

    if (_aspectRatio == CameraAspectRatioOption.ratio16x9) {
      return smoothPreview;
    }

    // For 4:3 or 1:1, keep full-width edge-to-edge camera with clean matte
    // framing, just like native mobile camera apps.
    return Center(
      child: AspectRatio(
        aspectRatio: _aspectRatio.portraitRatio,
        child: ClipRect(child: smoothPreview),
      ),
    );
  }

  Widget _buildTopToolbar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            children: <Widget>[
              _TopCircleBtn(
                icon: CupertinoIcons.back,
                onTap: () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: 10),
              _TopCircleBtn(
                icon: _flashIcon(_flashMode),
                onTap: _cycleFlashMode,
              ),
            ],
          ),
          GestureDetector(
            onTap: _cycleAspectRatio,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: CupertinoColors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: CupertinoColors.white.withValues(alpha: 0.14),
                ),
              ),
              child: Text(
                _aspectRatio.label,
                style: const TextStyle(
                  color: CupertinoColors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          _TopCircleBtn(
            icon: CupertinoIcons.gear_solid,
            onTap: () async {
              final navigator = Navigator.of(context);
              final settingsService = AppServicesScope.of(context).settings;
              await _stopImageStream();
              if (!mounted) return;
              await navigator.push(
                CupertinoPageRoute<void>(
                  builder: (_) => const SettingsScreen(showAppBarBack: true),
                ),
              );
              if (!mounted) return;
              final updated = settingsService.settings;
              setState(() => _aspectRatio = updated.aspectRatio);
              await _applyFlashMode(updated.flashMode);
              await _setZoom(updated.defaultZoom, force: true);
              await _startImageStream();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildZoomBar() {
    final presets = <double>[0.5, 1.0, 2.0];
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: CupertinoColors.black.withValues(alpha: 0.44),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: CupertinoColors.white.withValues(alpha: 0.16),
            ),
          ),
          child: Row(
        mainAxisSize: MainAxisSize.min,
        children: presets.map((z) {
          final isSupported = z >= _minZoom - 0.05 && z <= _maxZoom + 0.05;
          final isSelected = (_currentZoom - z).abs() < 0.15;
          final label = z == 0.5 ? '0.5x' : '${z.toInt()}x';
          return GestureDetector(
            onTap: isSupported ? () => _setZoom(z, force: true) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFFDCEBFF)
                    : CupertinoColors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: isSelected
                      ? AppTheme.cameraDark
                      : (isSupported
                          ? CupertinoColors.white
                          : CupertinoColors.white.withValues(alpha: 0.35)),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomToolbar(AppServices services) {
    final hold = _latestResult?.holdCount ?? 0;
    final req = _latestResult?.requiredFrames ?? 10;
    final holdProgress = (hold / req).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 0, 28, 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          AnimatedBuilder(
            animation: services.storage,
            builder: (context, _) {
              final latest = services.storage.latestPhoto;
              return GestureDetector(
                onTap: () async {
                  final navigator = Navigator.of(this.context);
                  await _stopImageStream();
                  if (!mounted) return;
                  await navigator.push(
                    CupertinoPageRoute<void>(
                      builder: (_) => const GalleryScreen(showBackButton: true),
                    ),
                  );
                  if (mounted) {
                    await _startImageStream();
                  }
                },
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: CupertinoColors.white.withValues(alpha: 0.85),
                      width: 2.2,
                    ),
                    color: CupertinoColors.black.withValues(alpha: 0.45),
                  ),
                  child: ClipOval(
                    child: latest != null
                        ? Image.file(File(latest.filePath), fit: BoxFit.cover)
                        : const Icon(
                            CupertinoIcons.photo_fill,
                            color: CupertinoColors.white,
                            size: 22,
                          ),
                  ),
                ),
              );
            },
          ),
          GestureDetector(
            onTap: _isCapturing ? null : () => _capturePhoto(autoCaptured: false),
            child: AnimatedBuilder(
              animation: _introGlowController,
              builder: (context, child) {
                return SizedBox(
                  width: 88,
                  height: 88,
                  child: CustomPaint(
                    painter: _ShutterRingPainter(
                      progress: hold > 0 ? holdProgress : 1.0,
                      active: hold > 0,
                      introGlowT: _introGlowController.value,
                    ),
                    child: child,
                  ),
                );
              },
              child: Center(
                child: Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.2, -0.25),
                      radius: 0.9,
                      colors: _isCapturing
                          ? const <Color>[
                              CupertinoColors.systemGrey,
                              CupertinoColors.systemGrey2,
                            ]
                          : const <Color>[
                              Color(0xFFB5D8FF),
                              AppTheme.electricBlue,
                            ],
                    ),
                    border: Border.all(
                      color: CupertinoColors.white,
                      width: 2.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: _cameras.length > 1 ? _switchCamera : null,
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: CupertinoColors.black.withValues(alpha: 0.45),
                shape: BoxShape.circle,
                border: Border.all(
                  color: CupertinoColors.white.withValues(alpha: 0.18),
                ),
              ),
              child: Icon(
                CupertinoIcons.arrow_2_circlepath,
                color: _cameras.length > 1
                    ? CupertinoColors.white
                    : CupertinoColors.white.withValues(alpha: 0.35),
                size: 25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopCircleBtn extends StatelessWidget {
  const _TopCircleBtn({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: CupertinoColors.black.withValues(alpha: 0.42),
              shape: BoxShape.circle,
              border: Border.all(
                color: CupertinoColors.white.withValues(alpha: 0.18),
              ),
            ),
            child: Icon(icon, color: CupertinoColors.white, size: 20),
          ),
        ),
      ),
    );
  }
}

class _ShutterRingPainter extends CustomPainter {
  const _ShutterRingPainter({
    required this.progress,
    required this.active,
    required this.introGlowT,
  });

  final double progress;
  final bool active;
  final double introGlowT;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(8);

    canvas.drawArc(
      rect,
      0,
      6.2831853,
      false,
      Paint()
        ..color = CupertinoColors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6,
    );
    canvas.drawArc(
      rect,
      -1.5707963,
      6.2831853 * progress,
      false,
      Paint()
        ..color = active ? AppTheme.smileGreen : CupertinoColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round,
    );

    // Sleek Gemini / Google Lens-style glowing sweep ring on camera open
    if (introGlowT > 0.0 && introGlowT < 1.0) {
      final fade = introGlowT < 0.78
          ? 1.0
          : ((1.0 - introGlowT) / 0.22).clamp(0.0, 1.0);
      final rotation = introGlowT * math.pi * 2.8;
      final glowRect = (Offset.zero & size).deflate(5);
      final sweepShader = SweepGradient(
        startAngle: 0.0,
        endAngle: math.pi * 2,
        transform: GradientRotation(rotation),
        colors: <Color>[
          const Color(0xFF4285F4).withValues(alpha: fade),
          const Color(0xFF34A853).withValues(alpha: fade),
          const Color(0xFFFBBC05).withValues(alpha: fade),
          const Color(0xFFEA4335).withValues(alpha: fade),
          const Color(0xFF4285F4).withValues(alpha: fade),
        ],
      ).createShader(glowRect);

      canvas.drawArc(
        glowRect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..shader = sweepShader
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
      canvas.drawArc(
        glowRect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..shader = sweepShader
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ShutterRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.active != active ||
        oldDelegate.introGlowT != introGlowT;
  }
}

class _LiveAiHudPanel extends StatelessWidget {
  const _LiveAiHudPanel({
    required this.result,
    required this.minHappyProb,
  });

  final FrameAnalysisResult? result;
  final double minHappyProb;

  @override
  Widget build(BuildContext context) {
    final str = AppServicesScope.of(context).settings.strings;
    final probs = result?.decision.probabilities ?? List<double>.filled(7, 0.0);
    final ema = result?.decision.happyEma ?? 0.0;
    final mouth = result?.face?.mouthWidthRatio ?? 0.0;
    final hold = result?.holdCount ?? 0;
    final req = result?.requiredFrames ?? 10;
    const exprKeys = <String>[
      'expr_angry',
      'expr_disgust',
      'expr_fearful',
      'expr_happy',
      'expr_neutral',
      'expr_sad',
      'expr_surprised',
    ];

    return IgnorePointer(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            width: 204,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: CupertinoColors.black.withValues(alpha: 0.56),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: CupertinoColors.white.withValues(alpha: 0.18),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  str.t('hud_title'),
                  style: const TextStyle(
                    color: AppTheme.electricBlueLight,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 4),
                for (int i = 0; i < SmileConstants.expressions.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1.2),
                    child: Row(
                      children: <Widget>[
                        SizedBox(
                          width: 64,
                          child: Text(
                            str.t(exprKeys[i]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: i == SmileConstants.happyId
                                  ? AppTheme.smileGreen
                                  : CupertinoColors.white.withValues(alpha: 0.85),
                              fontSize: 10.5,
                              fontWeight: i == SmileConstants.happyId
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: CupertinoColors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(2),
                            ),
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: (i < probs.length ? probs[i] : 0.0)
                                  .clamp(0.0, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: i == SmileConstants.happyId
                                      ? AppTheme.smileGreen
                                      : i == SmileConstants.surprisedId
                                      ? AppTheme.rejectedRed
                                      : AppTheme.electricBlueLight,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        SizedBox(
                          width: 28,
                          child: Text(
                            '${((i < probs.length ? probs[i] : 0.0) * 100).round()}%',
                            textAlign: TextAlign.right,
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
                Container(
                  height: 0.5,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  color: CupertinoColors.white.withValues(alpha: 0.20),
                ),
                Text(
                  '${str.t('hud_ema')} ${(ema * 100).round()}% • ${str.t('hud_min')} ${(minHappyProb * 100).round()}%',
                  style: const TextStyle(
                    color: CupertinoColors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${str.t('hud_mouth')} ${mouth.toStringAsFixed(2)} • ${str.t('hud_hold')} $hold/$req',
                  style: TextStyle(
                    color: CupertinoColors.white.withValues(alpha: 0.82),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
