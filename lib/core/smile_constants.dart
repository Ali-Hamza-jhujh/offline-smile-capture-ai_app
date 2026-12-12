import 'dart:ui';

/// Exact model paths and decision-gate parameters from Detection_Spec_Sheet.md
/// and smile_detection.py.
abstract final class SmileConstants {
  static const String yunetModelAsset =
      'assets/models/face_detection_yunet_2023mar.onnx';
  static const String ferModelAsset =
      'assets/models/facial_expression_recognition_mobilefacenet_2022july.onnx';

  static const List<String> expressions = <String>[
    'angry',
    'disgust',
    'fearful',
    'happy',
    'neutral',
    'sad',
    'surprised',
  ];

  static const int happyId = 3;
  static const int surprisedId = 6;

  /// Alignment targets used by the official OpenCV Zoo FER model (112x112).
  static const List<Offset> stdPoints = <Offset>[
    Offset(38.2946, 51.6963),
    Offset(73.5318, 51.5014),
    Offset(56.0252, 71.7366),
    Offset(41.5493, 92.3655),
    Offset(70.7299, 92.2041),
  ];

  static const int ferInputSize = 112;
  static const int yunetInputSize = 640;

  static const double defaultMinHappyProb = 0.58;
  static const double maxSurprisedProb = 0.20;
  static const double mouthWidthMin = 0.26;
  static const double emaAlpha = 0.40;
  static const int defaultRequiredFrames = 10;
  static const double cooldownSeconds = 3.0;
  static const double yunetScoreThreshold = 0.75;
  static const double yunetNmsThreshold = 0.30;
  static const int yunetTopK = 5000;
}
