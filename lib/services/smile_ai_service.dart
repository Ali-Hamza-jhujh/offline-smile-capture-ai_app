import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:image/image.dart' as img;

import '../core/smile_constants.dart';
import '../models/app_settings.dart';
import '../models/smile_detection_result.dart';
import 'yunet_fer_math.dart';

class CameraFrameSnapshot {
  const CameraFrameSnapshot({
    required this.isYuv420,
    required this.planes,
    required this.rowStrides,
    required this.uvPixelStride,
    required this.width,
    required this.height,
    required this.sensorOrientation,
    required this.isFrontCamera,
  });

  final bool isYuv420;
  final List<Uint8List> planes;
  final List<int> rowStrides;
  final int uvPixelStride;
  final int width;
  final int height;
  final int sensorOrientation;
  final bool isFrontCamera;
}

/// Real-time on-device Smile Detection service powered by:
/// 1. OpenCV Zoo YuNet (`face_detection_yunet_2023mar.onnx`)
/// 2. OpenCV Zoo MobileFaceNet FER (`facial_expression_recognition_mobilefacenet_2022july.onnx`)
class SmileAiService {
  SmileAiService();

  final OnnxRuntime _ort = OnnxRuntime();
  OrtSession? _yunetSession;
  OrtSession? _ferSession;

  bool _isInitialized = false;
  bool _isBusy = false;
  DateTime _lastProcessed = DateTime.fromMillisecondsSinceEpoch(0);

  double _happyEma = 0.0;
  int _smileHoldCount = 0;
  DateTime? _lastCaptureTime;

  bool get isInitialized => _isInitialized;
  double get happyEma => _happyEma;
  int get smileHoldCount => _smileHoldCount;

  Future<void> initialize() async {
    if (_isInitialized) return;
    _yunetSession = await _ort.createSessionFromAsset(
      SmileConstants.yunetModelAsset,
    );
    _ferSession = await _ort.createSessionFromAsset(
      SmileConstants.ferModelAsset,
    );
    _isInitialized = true;
  }

  void resetTracking() {
    _happyEma = 0.0;
    _smileHoldCount = 0;
  }

  void markCaptured() {
    _lastCaptureTime = DateTime.now();
    _smileHoldCount = 0;
  }

  double get cooldownRemainingSeconds {
    if (_lastCaptureTime == null) return 0.0;
    final elapsed =
        DateTime.now().difference(_lastCaptureTime!).inMilliseconds / 1000.0;
    final rem = SmileConstants.cooldownSeconds - elapsed;
    return rem > 0.0 ? rem : 0.0;
  }

  bool get inCooldown => cooldownRemainingSeconds > 0.0;

  /// Processes a live camera stream frame if the pipeline is idle and throttle
  /// interval has elapsed. Returns `null` when skipped due to busy/throttling.
  Future<FrameAnalysisResult?> processCameraImage({
    required CameraImage cameraImage,
    required int sensorOrientation,
    required bool isFrontCamera,
    required AppSettings settings,
  }) async {
    if (!_isInitialized || _yunetSession == null || _ferSession == null) {
      return null;
    }
    if (_isBusy) return null;

    final now = DateTime.now();
    if (now.difference(_lastProcessed).inMilliseconds < 80) {
      return null;
    }

    _isBusy = true;
    _lastProcessed = now;

    try {
      final prepared = await _prepareCameraFrameInIsolate(
        cameraImage: cameraImage,
        sensorOrientation: sensorOrientation,
        isFrontCamera: isFrontCamera,
      );
      if (prepared == null) return null;

      return await _runPipelineOnOrientedRgb(
        oriented: prepared.oriented,
        yunetInputTensor: prepared.yunetTensor,
        yunetScale: prepared.scale,
        isFrontCamera: isFrontCamera,
        settings: settings,
        updateTemporalState: true,
      );
    } catch (e) {
      debugPrint('Frame processing skipped: $e');
      return null;
    } finally {
      _isBusy = false;
    }
  }

  /// Analyzes a saved JPEG/PNG file (used for manual shutter captures so the
  /// preview screen still reports expression & smile confidence).
  Future<({DetectedFace? face, SmileDecision decision})> analyzeImageFile(
    String filePath, {
    double minHappyProb = SmileConstants.defaultMinHappyProb,
  }) async {
    if (!_isInitialized || _yunetSession == null || _ferSession == null) {
      return (face: null, decision: SmileDecision.empty());
    }

    final bytes = await File(filePath).readAsBytes();
    final prepared = await Isolate.run(() {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;
      final upright = img.bakeOrientation(decoded);
      final w = upright.width;
      final h = upright.height;
      final rgbBytes = Uint8List(w * h * 3);
      int idx = 0;
      for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
          final p = upright.getPixel(x, y);
          rgbBytes[idx++] = p.r.toInt();
          rgbBytes[idx++] = p.g.toInt();
          rgbBytes[idx++] = p.b.toInt();
        }
      }
      final yunetPrep = YuNetFerMath.buildYuNetInputTensor(rgbBytes, w, h);
      return (
        oriented: OrientedRgbImage(rgbBytes: rgbBytes, width: w, height: h),
        yunetTensor: yunetPrep.tensor,
        scale: yunetPrep.scale,
      );
    });

    if (prepared == null) {
      return (face: null, decision: SmileDecision.empty());
    }

    final face = await _detectLargestFace(prepared.yunetTensor, prepared.scale);
    if (face == null) {
      return (face: null, decision: SmileDecision.empty());
    }

    final probs = await _predictExpression(
      prepared.oriented.rgbBytes,
      prepared.oriented.width,
      prepared.oriented.height,
      face.landmarks5,
    );
    if (probs == null) {
      return (
        face: face,
        decision: SmileDecision.empty(
          status: 'Face the camera',
          category: SmileStatusCategory.alignWarning,
        ),
      );
    }

    final happy = probs[SmileConstants.happyId];
    final decision = YuNetFerMath.evaluateGenuineSmile(
      probs: probs,
      happyEma: happy,
      mouthWidthRatio: face.mouthWidthRatio,
      minHappyProb: minHappyProb,
    );
    return (face: face, decision: decision);
  }

  Future<FrameAnalysisResult> _runPipelineOnOrientedRgb({
    required OrientedRgbImage oriented,
    required Float32List yunetInputTensor,
    required double yunetScale,
    required bool isFrontCamera,
    required AppSettings settings,
    required bool updateTemporalState,
  }) async {
    final cooldownLeft = cooldownRemainingSeconds;
    final currentlyInCooldown = cooldownLeft > 0.0;
    final requiredFrames = settings.requiredHoldFrames;

    final faces = await _detectFaces(yunetInputTensor, yunetScale);
    if (faces.isEmpty) {
      if (updateTemporalState) {
        _smileHoldCount = 0;
        _happyEma = 0.0;
      }
      return FrameAnalysisResult(
        face: null,
        allFaces: const <DetectedFace>[],
        smilingFacesCount: 0,
        decision: currentlyInCooldown
            ? SmileDecision.empty(
                status: 'Saved - wait ${cooldownLeft.ceil()}s',
                category: SmileStatusCategory.cooldown,
              )
            : SmileDecision.empty(),
        holdCount: 0,
        requiredFrames: requiredFrames,
        inCooldown: currentlyInCooldown,
        cooldownRemaining: cooldownLeft,
        imageWidth: oriented.width,
        imageHeight: oriented.height,
        isFrontCamera: isFrontCamera,
      );
    }

    final face = faces.first;
    final facesToCheck = settings.groupSmileMode
        ? faces.take(4).toList(growable: false)
        : <DetectedFace>[face];

    SmileDecision? primaryDecision;
    int smilingCount = 0;

    for (int i = 0; i < facesToCheck.length; i++) {
      final targetFace = facesToCheck[i];
      final probs = await _predictExpression(
        oriented.rgbBytes,
        oriented.width,
        oriented.height,
        targetFace.landmarks5,
      );
      if (probs == null) {
        if (i == 0) {
          primaryDecision = SmileDecision.empty(
            status: 'Face the camera',
            category: SmileStatusCategory.alignWarning,
          );
        }
        continue;
      }

      final happyProb = probs[SmileConstants.happyId];
      final emaForFace = i == 0
          ? (_happyEma == 0.0
              ? happyProb
              : SmileConstants.emaAlpha * happyProb +
                    (1.0 - SmileConstants.emaAlpha) * _happyEma)
          : happyProb;

      if (i == 0 && updateTemporalState) {
        _happyEma = emaForFace;
      }

      final eval = YuNetFerMath.evaluateGenuineSmile(
        probs: probs,
        happyEma: emaForFace,
        mouthWidthRatio: targetFace.mouthWidthRatio,
        minHappyProb: settings.minHappyProb,
      );
      if (eval.isGenuine) {
        smilingCount++;
      }
      primaryDecision ??= eval;
    }

    var decision = primaryDecision ??
        SmileDecision.empty(
          status: 'Face the camera',
          category: SmileStatusCategory.alignWarning,
        );

    if (settings.groupSmileMode && facesToCheck.length > 1) {
      final everyoneSmiling = smilingCount == facesToCheck.length;
      if (!everyoneSmiling) {
        decision = SmileDecision(
          isGenuine: false,
          statusMessage:
              'Everyone smile! ($smilingCount/${facesToCheck.length})',
          category: smilingCount > 0
              ? SmileStatusCategory.weakSmile
              : decision.category,
          happyProb: decision.happyProb,
          happyEma: decision.happyEma,
          surprisedProb: decision.surprisedProb,
          topExpression: decision.topExpression,
          probabilities: decision.probabilities,
        );
      } else {
        decision = SmileDecision(
          isGenuine: true,
          statusMessage:
              'All ${facesToCheck.length} smiling!',
          category: SmileStatusCategory.confirmed,
          happyProb: decision.happyProb,
          happyEma: decision.happyEma,
          surprisedProb: decision.surprisedProb,
          topExpression: decision.topExpression,
          probabilities: decision.probabilities,
        );
      }
    }

    if (currentlyInCooldown) {
      if (updateTemporalState) _smileHoldCount = 0;
      decision = SmileDecision(
        isGenuine: false,
        statusMessage: 'Saved - wait ${cooldownLeft.ceil()}s',
        category: SmileStatusCategory.cooldown,
        happyProb: decision.happyProb,
        happyEma: decision.happyEma,
        surprisedProb: decision.surprisedProb,
        topExpression: decision.topExpression,
        probabilities: decision.probabilities,
      );
    } else if (decision.isGenuine) {
      final quality = YuNetFerMath.computeFrameQuality(oriented);
      if (quality.isTooDark || quality.isBlurry) {
        if (updateTemporalState) _smileHoldCount = 0;
        decision = SmileDecision(
          isGenuine: false,
          statusMessage:
              quality.isTooDark ? 'Too dark - add light' : 'Hold steady - blurry',
          category: SmileStatusCategory.alignWarning,
          happyProb: decision.happyProb,
          happyEma: decision.happyEma,
          surprisedProb: decision.surprisedProb,
          topExpression: decision.topExpression,
          probabilities: decision.probabilities,
        );
      } else if (updateTemporalState) {
        _smileHoldCount += 1;
      }
    } else {
      if (updateTemporalState) _smileHoldCount = 0;
    }

    return FrameAnalysisResult(
      face: face,
      allFaces: facesToCheck,
      smilingFacesCount: smilingCount,
      decision: decision,
      holdCount: _smileHoldCount,
      requiredFrames: requiredFrames,
      inCooldown: currentlyInCooldown,
      cooldownRemaining: cooldownLeft,
      imageWidth: oriented.width,
      imageHeight: oriented.height,
      isFrontCamera: isFrontCamera,
    );
  }

  Future<DetectedFace?> _detectLargestFace(
    Float32List yunetTensor,
    double scale,
  ) async {
    final faces = await _detectFaces(yunetTensor, scale);
    return faces.isEmpty ? null : faces.first;
  }

  Future<List<DetectedFace>> _detectFaces(
    Float32List yunetTensor,
    double scale,
  ) async {
    final session = _yunetSession;
    if (session == null) return const <DetectedFace>[];

    OrtValue? inputOrt;
    Map<String, OrtValue>? outputs;
    try {
      inputOrt = await OrtValue.fromList(yunetTensor, const <int>[
        1,
        3,
        SmileConstants.yunetInputSize,
        SmileConstants.yunetInputSize,
      ]);
      final inputName = session.inputNames.isNotEmpty
          ? session.inputNames.first
          : 'input';
      outputs = await session.run(<String, OrtValue>{inputName: inputOrt});

      final parsed = <String, List<double>>{};
      for (final entry in outputs.entries) {
        final raw = await entry.value.asFlattenedList();
        parsed[entry.key] = raw
            .map((e) => (e as num).toDouble())
            .toList(growable: false);
      }

      return YuNetFerMath.decodeYuNetFaces(outputs: parsed, scale: scale);
    } catch (e) {
      debugPrint('YuNet inference error: $e');
      return const <DetectedFace>[];
    } finally {
      await inputOrt?.dispose();
      if (outputs != null) {
        for (final val in outputs.values) {
          await val.dispose();
        }
      }
    }
  }

  Future<List<double>?> _predictExpression(
    Uint8List rgbBytes,
    int width,
    int height,
    List<Offset> landmarks5,
  ) async {
    final session = _ferSession;
    if (session == null) return null;

    final ferTensor = YuNetFerMath.buildFerInputTensor(
      rgbBytes,
      width,
      height,
      landmarks5,
    );
    if (ferTensor == null) return null;

    OrtValue? inputOrt;
    Map<String, OrtValue>? outputs;
    try {
      inputOrt = await OrtValue.fromList(ferTensor, const <int>[
        1,
        3,
        SmileConstants.ferInputSize,
        SmileConstants.ferInputSize,
      ]);
      final inputName = session.inputNames.isNotEmpty
          ? session.inputNames.first
          : 'data';
      outputs = await session.run(<String, OrtValue>{inputName: inputOrt});

      final outValue =
          outputs['label'] ??
          (outputs.isNotEmpty ? outputs.values.first : null);
      if (outValue == null) return null;

      final raw = await outValue.asFlattenedList();
      final logits = raw
          .map((e) => (e as num).toDouble())
          .toList(growable: false);
      return YuNetFerMath.softmax(logits);
    } catch (e) {
      debugPrint('FER inference error: $e');
      return null;
    } finally {
      await inputOrt?.dispose();
      if (outputs != null) {
        for (final val in outputs.values) {
          await val.dispose();
        }
      }
    }
  }

  Future<({OrientedRgbImage oriented, Float32List yunetTensor, double scale})?>
  _prepareCameraFrameInIsolate({
    required CameraImage cameraImage,
    required int sensorOrientation,
    required bool isFrontCamera,
  }) async {
    final width = cameraImage.width;
    final height = cameraImage.height;
    final planes = cameraImage.planes;
    if (planes.isEmpty) return null;

    if (cameraImage.format.group == ImageFormatGroup.yuv420 &&
        planes.length >= 3) {
      final yBytes = Uint8List.fromList(planes[0].bytes);
      final uBytes = Uint8List.fromList(planes[1].bytes);
      final vBytes = Uint8List.fromList(planes[2].bytes);
      final yRowStride = planes[0].bytesPerRow;
      final uvRowStride = planes[1].bytesPerRow;
      final uvPixelStride = planes[1].bytesPerPixel ?? 1;

      return Isolate.run(() {
        final oriented = YuNetFerMath.yuv420ToOrientedRgb(
          yBytes: yBytes,
          uBytes: uBytes,
          vBytes: vBytes,
          width: width,
          height: height,
          yRowStride: yRowStride,
          uvRowStride: uvRowStride,
          uvPixelStride: uvPixelStride,
          rotationDegrees: sensorOrientation,
          mirrorHorizontal: isFrontCamera,
        );
        final yunet = YuNetFerMath.buildYuNetInputTensor(
          oriented.rgbBytes,
          oriented.width,
          oriented.height,
        );
        return (
          oriented: oriented,
          yunetTensor: yunet.tensor,
          scale: yunet.scale,
        );
      });
    }

    if (cameraImage.format.group == ImageFormatGroup.bgra8888) {
      final bgraBytes = Uint8List.fromList(planes[0].bytes);
      final bytesPerRow = planes[0].bytesPerRow;
      // On iOS BGRA8888 camera streams, frames usually arrive already rotated
      // or with sensorOrientation 0/90 depending on device configuration.
      final rot = Platform.isIOS ? 0 : sensorOrientation;

      return Isolate.run(() {
        final oriented = YuNetFerMath.bgra8888ToOrientedRgb(
          bgraBytes: bgraBytes,
          width: width,
          height: height,
          bytesPerRow: bytesPerRow,
          rotationDegrees: rot,
          mirrorHorizontal: isFrontCamera,
        );
        final yunet = YuNetFerMath.buildYuNetInputTensor(
          oriented.rgbBytes,
          oriented.width,
          oriented.height,
        );
        return (
          oriented: oriented,
          yunetTensor: yunet.tensor,
          scale: yunet.scale,
        );
      });
    }

    return null;
  }

  /// Synchronously copies camera plane bytes so a verified smiling frame can
  /// be encoded later if the user stops smiling during `takePicture()`.
  CameraFrameSnapshot? captureFrameSnapshot(
    CameraImage image, {
    required int sensorOrientation,
    required bool isFrontCamera,
  }) {
    final planes = image.planes;
    if (planes.isEmpty) return null;
    if (image.format.group == ImageFormatGroup.yuv420 && planes.length >= 3) {
      return CameraFrameSnapshot(
        isYuv420: true,
        planes: <Uint8List>[
          Uint8List.fromList(planes[0].bytes),
          Uint8List.fromList(planes[1].bytes),
          Uint8List.fromList(planes[2].bytes),
        ],
        rowStrides: <int>[
          planes[0].bytesPerRow,
          planes[1].bytesPerRow,
          planes[2].bytesPerRow,
        ],
        uvPixelStride: planes[1].bytesPerPixel ?? 1,
        width: image.width,
        height: image.height,
        sensorOrientation: sensorOrientation,
        isFrontCamera: isFrontCamera,
      );
    }
    if (image.format.group == ImageFormatGroup.bgra8888) {
      return CameraFrameSnapshot(
        isYuv420: false,
        planes: <Uint8List>[Uint8List.fromList(planes[0].bytes)],
        rowStrides: <int>[planes[0].bytesPerRow],
        uvPixelStride: 1,
        width: image.width,
        height: image.height,
        sensorOrientation: sensorOrientation,
        isFrontCamera: isFrontCamera,
      );
    }
    return null;
  }

  /// Encodes a previously captured smiling [CameraFrameSnapshot] to a JPEG
  /// file in the system temp directory.
  Future<String?> encodeSnapshotToTempJpeg(
    CameraFrameSnapshot? snapshot,
  ) async {
    if (snapshot == null) return null;
    final jpgBytes = await Isolate.run(() {
      final oriented = snapshot.isYuv420
          ? YuNetFerMath.yuv420ToOrientedRgb(
              yBytes: snapshot.planes[0],
              uBytes: snapshot.planes[1],
              vBytes: snapshot.planes[2],
              width: snapshot.width,
              height: snapshot.height,
              yRowStride: snapshot.rowStrides[0],
              uvRowStride: snapshot.rowStrides[1],
              uvPixelStride: snapshot.uvPixelStride,
              rotationDegrees: snapshot.sensorOrientation,
              mirrorHorizontal: snapshot.isFrontCamera,
            )
          : YuNetFerMath.bgra8888ToOrientedRgb(
              bgraBytes: snapshot.planes[0],
              width: snapshot.width,
              height: snapshot.height,
              bytesPerRow: snapshot.rowStrides[0],
              rotationDegrees: Platform.isIOS
                  ? 0
                  : snapshot.sensorOrientation,
              mirrorHorizontal: snapshot.isFrontCamera,
            );

      final rgbImage = img.Image.fromBytes(
        width: oriented.width,
        height: oriented.height,
        bytes: oriented.rgbBytes.buffer,
        numChannels: 3,
      );
      return img.encodeJpg(rgbImage, quality: 92);
    });
    final path =
        '${Directory.systemTemp.path}/smile_fallback_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(path).writeAsBytes(jpgBytes);
    return path;
  }

  Future<void> dispose() async {
    _isInitialized = false;
    await _yunetSession?.close();
    await _ferSession?.close();
    _yunetSession = null;
    _ferSession = null;
  }
}
