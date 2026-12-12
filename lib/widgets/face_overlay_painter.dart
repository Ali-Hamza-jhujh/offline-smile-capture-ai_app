import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../core/app_theme.dart';
import '../models/smile_detection_result.dart';

/// Paints the YuNet face bounding box, 5 landmarks, and mouth gate box
/// mapped with BoxFit.cover onto the live preview canvas.
class FaceOverlayPainter extends CustomPainter {
  const FaceOverlayPainter({required this.result});

  final FrameAnalysisResult? result;

  @override
  void paint(Canvas canvas, Size size) {
    final analysis = result;
    if (analysis == null ||
        analysis.face == null ||
        analysis.imageWidth <= 0 ||
        analysis.imageHeight <= 0) {
      return;
    }

    final face = analysis.face!;
    final decision = analysis.decision;
    final imgW = analysis.imageWidth.toDouble();
    final imgH = analysis.imageHeight.toDouble();

    final scale = math.max(size.width / imgW, size.height / imgH);
    final offsetX = (size.width - imgW * scale) / 2.0;
    final offsetY = (size.height - imgH * scale) / 2.0;

    Offset mapPoint(Offset p) =>
        Offset(p.dx * scale + offsetX, p.dy * scale + offsetY);

    Rect mapRect(Rect r) => Rect.fromLTRB(
      r.left * scale + offsetX,
      r.top * scale + offsetY,
      r.right * scale + offsetX,
      r.bottom * scale + offsetY,
    );

    final bool genuine = decision.isGenuine;
    final Color faceColor;
    if (genuine) {
      faceColor = AppTheme.smileGreen;
    } else if (decision.category == SmileStatusCategory.neutral) {
      faceColor = CupertinoColors.white.withValues(alpha: 0.85);
    } else if (decision.category == SmileStatusCategory.mouthOpen ||
        decision.category == SmileStatusCategory.notSmile) {
      faceColor = AppTheme.rejectedRed;
    } else {
      faceColor = AppTheme.searchingOrange;
    }

    final faceRect = mapRect(face.boundingBox);

    // Subtle face rectangle
    final boxPaint = Paint()
      ..color = faceColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawRRect(
      RRect.fromRectAndRadius(faceRect, const Radius.circular(14)),
      boxPaint,
    );

    // Crisp corner brackets for professional camera feel
    _drawCornerBrackets(canvas, faceRect, faceColor, genuine ? 3.2 : 2.4);

    // Draw subtle corner brackets for any additional faces in Group Smile Mode
    if (analysis.allFaces.length > 1) {
      for (int i = 1; i < analysis.allFaces.length; i++) {
        final extraRect = mapRect(analysis.allFaces[i].boundingBox);
        _drawCornerBrackets(
          canvas,
          extraRect,
          faceColor.withValues(alpha: 0.8),
          2.0,
        );
      }
    }

    // 5 facial landmarks (eyes, nose, mouth corners)
    final dotPaint = Paint()
      ..color = faceColor
      ..style = PaintingStyle.fill;
    for (final pt in face.landmarks5) {
      canvas.drawCircle(mapPoint(pt), 2.8, dotPaint);
    }

    // Mouth gate box: Green when accepted, Red when rejected
    final mouthRect = mapRect(face.mouthBoundingBox);
    final mouthColor = genuine ? AppTheme.smileHudGreen : AppTheme.rejectedRed;
    final mouthPaint = Paint()
      ..color = mouthColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = genuine ? 2.2 : 1.4;
    canvas.drawRRect(
      RRect.fromRectAndRadius(mouthRect, const Radius.circular(6)),
      mouthPaint,
    );
  }

  void _drawCornerBrackets(
    Canvas canvas,
    Rect rect,
    Color color,
    double strokeWidth,
  ) {
    final len = math.min(rect.width, rect.height) * 0.18;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Top-left
    canvas.drawLine(rect.topLeft, rect.topLeft + Offset(len, 0), paint);
    canvas.drawLine(rect.topLeft, rect.topLeft + Offset(0, len), paint);
    // Top-right
    canvas.drawLine(rect.topRight, rect.topRight + Offset(-len, 0), paint);
    canvas.drawLine(rect.topRight, rect.topRight + Offset(0, len), paint);
    // Bottom-left
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft + Offset(len, 0), paint);
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft + Offset(0, -len), paint);
    // Bottom-right
    canvas.drawLine(
      rect.bottomRight,
      rect.bottomRight + Offset(-len, 0),
      paint,
    );
    canvas.drawLine(
      rect.bottomRight,
      rect.bottomRight + Offset(0, -len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant FaceOverlayPainter oldDelegate) {
    return oldDelegate.result != result;
  }
}
