import 'dart:ui';

enum SmileStatusCategory {
  noFace,
  neutral,
  mouthOpen,
  weakSmile,
  notSmile,
  alignWarning,
  confirmed,
  captured,
  cooldown,
}

/// Detected face in pixel coordinates of the oriented camera frame.
class DetectedFace {
  const DetectedFace({
    required this.boundingBox,
    required this.landmarks5,
    required this.score,
  });

  final Rect boundingBox;

  /// 5 facial landmarks: rightEye, leftEye, noseTip, rightMouth, leftMouth.
  final List<Offset> landmarks5;
  final double score;

  double get mouthWidthRatio {
    if (landmarks5.length < 5) return 0.0;
    final mouthDistance = (landmarks5[3] - landmarks5[4]).distance;
    final fw = boundingBox.width > 1.0 ? boundingBox.width : 1.0;
    return mouthDistance / fw;
  }

  Rect get mouthBoundingBox {
    if (landmarks5.length < 5) return Rect.zero;
    final m0 = landmarks5[3];
    final m1 = landmarks5[4];
    final mx0 = m0.dx < m1.dx ? m0.dx : m1.dx;
    final my0 = m0.dy < m1.dy ? m0.dy : m1.dy;
    final mx1 = m0.dx > m1.dx ? m0.dx : m1.dx;
    final my1 = m0.dy > m1.dy ? m0.dy : m1.dy;
    final width = (mx1 - mx0).abs();
    final padX = width * 0.25 < 8.0 ? 8.0 : width * 0.25;
    final padY = width * 0.45 < 10.0 ? 10.0 : width * 0.45;
    return Rect.fromLTRB(mx0 - padX, my0 - padY * 0.5, mx1 + padX, my1 + padY);
  }
}

class SmileDecision {
  const SmileDecision({
    required this.isGenuine,
    required this.statusMessage,
    required this.category,
    required this.happyProb,
    required this.happyEma,
    required this.surprisedProb,
    required this.topExpression,
    required this.probabilities,
  });

  final bool isGenuine;
  final String statusMessage;
  final SmileStatusCategory category;
  final double happyProb;
  final double happyEma;
  final double surprisedProb;
  final String topExpression;
  final List<double> probabilities;

  static SmileDecision empty({
    String status = 'Look at the camera',
    SmileStatusCategory category = SmileStatusCategory.noFace,
  }) {
    return SmileDecision(
      isGenuine: false,
      statusMessage: status,
      category: category,
      happyProb: 0.0,
      happyEma: 0.0,
      surprisedProb: 0.0,
      topExpression: 'neutral',
      probabilities: List<double>.filled(7, 0.0),
    );
  }
}

class FrameAnalysisResult {
  const FrameAnalysisResult({
    required this.face,
    required this.decision,
    required this.holdCount,
    required this.requiredFrames,
    required this.inCooldown,
    required this.cooldownRemaining,
    required this.imageWidth,
    required this.imageHeight,
    required this.isFrontCamera,
    this.allFaces = const <DetectedFace>[],
    this.smilingFacesCount = 0,
  });

  final DetectedFace? face;
  final List<DetectedFace> allFaces;
  final int smilingFacesCount;
  final SmileDecision decision;
  final int holdCount;
  final int requiredFrames;
  final bool inCooldown;
  final double cooldownRemaining;
  final int imageWidth;
  final int imageHeight;
  final bool isFrontCamera;

  int get totalFacesCount =>
      allFaces.isNotEmpty ? allFaces.length : (face != null ? 1 : 0);
}
