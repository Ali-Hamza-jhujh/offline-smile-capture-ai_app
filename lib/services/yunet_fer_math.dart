import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../core/smile_constants.dart';
import '../models/smile_detection_result.dart';

/// 2D Similarity Transform:
/// [ u ] = [ a  -b ] [ x ] + [ tx ]
/// [ v ]   [ b   a ] [ y ]   [ ty ]
class SimilarityTransform {
  const SimilarityTransform({
    required this.a,
    required this.b,
    required this.tx,
    required this.ty,
  });

  final double a;
  final double b;
  final double tx;
  final double ty;

  /// Closed-form least-squares similarity transform (scale + rotation + translation),
  /// matching OpenCV's estimateAffinePartial2D for clean 5-point landmarks.
  static SimilarityTransform? estimate(List<Offset> src, List<Offset> dst) {
    if (src.length != dst.length || src.length < 2) return null;
    final n = src.length;

    double meanSrcX = 0.0;
    double meanSrcY = 0.0;
    double meanDstX = 0.0;
    double meanDstY = 0.0;
    for (int i = 0; i < n; i++) {
      meanSrcX += src[i].dx;
      meanSrcY += src[i].dy;
      meanDstX += dst[i].dx;
      meanDstY += dst[i].dy;
    }
    meanSrcX /= n;
    meanSrcY /= n;
    meanDstX /= n;
    meanDstY /= n;

    double denom = 0.0;
    double numA = 0.0;
    double numB = 0.0;
    for (int i = 0; i < n; i++) {
      final dx = src[i].dx - meanSrcX;
      final dy = src[i].dy - meanSrcY;
      final du = dst[i].dx - meanDstX;
      final dv = dst[i].dy - meanDstY;
      denom += dx * dx + dy * dy;
      numA += dx * du + dy * dv;
      numB += dx * dv - dy * du;
    }

    if (denom < 1e-8) return null;
    final a = numA / denom;
    final b = numB / denom;
    if (a * a + b * b < 1e-10) return null;

    final tx = meanDstX - (a * meanSrcX - b * meanSrcY);
    final ty = meanDstY - (b * meanSrcX + a * meanSrcY);
    return SimilarityTransform(a: a, b: b, tx: tx, ty: ty);
  }
}

/// Prepared RGB image in upright display orientation.
class OrientedRgbImage {
  const OrientedRgbImage({
    required this.rgbBytes,
    required this.width,
    required this.height,
  });

  /// Tightly packed RGB bytes (length = width * height * 3).
  final Uint8List rgbBytes;
  final int width;
  final int height;
}

abstract final class YuNetFerMath {
  static List<double> softmax(List<double> logits) {
    if (logits.isEmpty) return const <double>[];
    double maxVal = logits[0];
    for (int i = 1; i < logits.length; i++) {
      if (logits[i] > maxVal) maxVal = logits[i];
    }
    final exps = List<double>.filled(logits.length, 0.0);
    double sum = 0.0;
    for (int i = 0; i < logits.length; i++) {
      final v = math.exp(logits[i] - maxVal);
      exps[i] = v;
      sum += v;
    }
    if (sum <= 0.0) {
      return List<double>.filled(logits.length, 1.0 / logits.length);
    }
    for (int i = 0; i < logits.length; i++) {
      exps[i] /= sum;
    }
    return exps;
  }

  /// Prepares [1, 3, 640, 640] NCHW float32 BGR tensor in [0..255] with
  /// top-left letterbox padding, matching OpenCV FaceDetectorYN preprocessing.
  static ({Float32List tensor, double scale}) buildYuNetInputTensor(
    Uint8List rgbBytes,
    int srcW,
    int srcH, {
    int inputSize = SmileConstants.yunetInputSize,
  }) {
    final scale = math.min(inputSize / srcW, inputSize / srcH);
    final nw = (srcW * scale).round().clamp(1, inputSize);
    final nh = (srcH * scale).round().clamp(1, inputSize);

    final planeSize = inputSize * inputSize;
    final tensor = Float32List(3 * planeSize);
    final bOffset = 0;
    final gOffset = planeSize;
    final rOffset = 2 * planeSize;

    final invScaleX = srcW / nw;
    final invScaleY = srcH / nh;

    for (int dy = 0; dy < nh; dy++) {
      final fy = dy * invScaleY;
      final y0 = fy.floor().clamp(0, srcH - 1);
      final y1 = (y0 + 1).clamp(0, srcH - 1);
      final wy = fy - y0;
      final rowBase0 = y0 * srcW;
      final rowBase1 = y1 * srcW;
      final dstRow = dy * inputSize;

      for (int dx = 0; dx < nw; dx++) {
        final fx = dx * invScaleX;
        final x0 = fx.floor().clamp(0, srcW - 1);
        final x1 = (x0 + 1).clamp(0, srcW - 1);
        final wx = fx - x0;

        final i00 = (rowBase0 + x0) * 3;
        final i01 = (rowBase0 + x1) * 3;
        final i10 = (rowBase1 + x0) * 3;
        final i11 = (rowBase1 + x1) * 3;

        final w00 = (1.0 - wx) * (1.0 - wy);
        final w01 = wx * (1.0 - wy);
        final w10 = (1.0 - wx) * wy;
        final w11 = wx * wy;

        final r =
            rgbBytes[i00] * w00 +
            rgbBytes[i01] * w01 +
            rgbBytes[i10] * w10 +
            rgbBytes[i11] * w11;
        final g =
            rgbBytes[i00 + 1] * w00 +
            rgbBytes[i01 + 1] * w01 +
            rgbBytes[i10 + 1] * w10 +
            rgbBytes[i11 + 1] * w11;
        final b =
            rgbBytes[i00 + 2] * w00 +
            rgbBytes[i01 + 2] * w01 +
            rgbBytes[i10 + 2] * w10 +
            rgbBytes[i11 + 2] * w11;

        final outIdx = dstRow + dx;
        tensor[bOffset + outIdx] = b;
        tensor[gOffset + outIdx] = g;
        tensor[rOffset + outIdx] = r;
      }
    }

    return (tensor: tensor, scale: scale);
  }

  /// Decodes YuNet multi-stride outputs (`cls_{s}`, `obj_{s}`, `bbox_{s}`,
  /// `kps_{s}` for s in {8, 16, 32}), applies NMS, and returns all kept faces
  /// sorted from largest bounding box area to smallest.
  static List<DetectedFace> decodeYuNetFaces({
    required Map<String, List<double>> outputs,
    required double scale,
    int inputSize = SmileConstants.yunetInputSize,
    double scoreThreshold = SmileConstants.yunetScoreThreshold,
    double nmsThreshold = SmileConstants.yunetNmsThreshold,
    int topK = SmileConstants.yunetTopK,
  }) {
    final candidates = <DetectedFace>[];

    for (final stride in const <int>[8, 16, 32]) {
      final cls = outputs['cls_$stride'];
      final obj = outputs['obj_$stride'];
      final bbox = outputs['bbox_$stride'];
      final kps = outputs['kps_$stride'];
      if (cls == null || obj == null || bbox == null || kps == null) {
        continue;
      }

      final cols = inputSize ~/ stride;
      final rows = inputSize ~/ stride;

      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          final idx = r * cols + c;
          if (idx >= cls.length || idx >= obj.length) continue;

          final clsVal = cls[idx].clamp(0.0, 1.0);
          final objVal = obj[idx].clamp(0.0, 1.0);
          final score = math.sqrt(clsVal * objVal);
          if (score < scoreThreshold) continue;

          final bIdx = idx * 4;
          final kIdx = idx * 10;
          if (bIdx + 3 >= bbox.length || kIdx + 9 >= kps.length) continue;

          final cx = (c + bbox[bIdx]) * stride;
          final cy = (r + bbox[bIdx + 1]) * stride;
          final bw = math.exp(bbox[bIdx + 2]) * stride;
          final bh = math.exp(bbox[bIdx + 3]) * stride;

          final x = (cx - bw * 0.5) / scale;
          final y = (cy - bh * 0.5) / scale;
          final w = bw / scale;
          final h = bh / scale;

          final landmarks = <Offset>[
            for (int k = 0; k < 5; k++)
              Offset(
                (c + kps[kIdx + k * 2]) * stride / scale,
                (r + kps[kIdx + k * 2 + 1]) * stride / scale,
              ),
          ];

          candidates.add(
            DetectedFace(
              boundingBox: Rect.fromLTWH(x, y, w, h),
              landmarks5: landmarks,
              score: score,
            ),
          );
        }
      }
    }

    if (candidates.isEmpty) return const <DetectedFace>[];

    candidates.sort((a, b) => b.score.compareTo(a.score));
    final limit = candidates.length > topK ? topK : candidates.length;
    final kept = <DetectedFace>[];

    for (int i = 0; i < limit; i++) {
      final current = candidates[i];
      bool suppressed = false;
      for (final accepted in kept) {
        if (_iou(current.boundingBox, accepted.boundingBox) > nmsThreshold) {
          suppressed = true;
          break;
        }
      }
      if (!suppressed) {
        kept.add(current);
      }
    }

    kept.sort((a, b) {
      final areaA = a.boundingBox.width * a.boundingBox.height;
      final areaB = b.boundingBox.width * b.boundingBox.height;
      return areaB.compareTo(areaA);
    });
    return kept;
  }

  /// Decodes YuNet multi-stride outputs (`cls_{s}`, `obj_{s}`, `bbox_{s}`,
  /// `kps_{s}` for s in {8, 16, 32}), applies NMS, and returns the largest face.
  static DetectedFace? decodeYuNetLargestFace({
    required Map<String, List<double>> outputs,
    required double scale,
    int inputSize = SmileConstants.yunetInputSize,
    double scoreThreshold = SmileConstants.yunetScoreThreshold,
    double nmsThreshold = SmileConstants.yunetNmsThreshold,
    int topK = SmileConstants.yunetTopK,
  }) {
    final faces = decodeYuNetFaces(
      outputs: outputs,
      scale: scale,
      inputSize: inputSize,
      scoreThreshold: scoreThreshold,
      nmsThreshold: nmsThreshold,
      topK: topK,
    );
    return faces.isEmpty ? null : faces.first;
  }

  static double _iou(Rect a, Rect b) {
    final interLeft = math.max(a.left, b.left);
    final interTop = math.max(a.top, b.top);
    final interRight = math.min(a.right, b.right);
    final interBottom = math.min(a.bottom, b.bottom);
    final interW = math.max(0.0, interRight - interLeft);
    final interH = math.max(0.0, interBottom - interTop);
    final interArea = interW * interH;
    if (interArea <= 0.0) return 0.0;
    final unionArea = a.width * a.height + b.width * b.height - interArea;
    return unionArea > 0.0 ? interArea / unionArea : 0.0;
  }

  /// Aligns the face into 112x112 via similarity warp to [SmileConstants.stdPoints]
  /// and produces the [1, 3, 112, 112] NCHW RGB tensor normalized via (x/255 - 0.5)/0.5.
  static Float32List? buildFerInputTensor(
    Uint8List rgbBytes,
    int srcW,
    int srcH,
    List<Offset> landmarks5,
  ) {
    final tfm = SimilarityTransform.estimate(
      landmarks5,
      SmileConstants.stdPoints,
    );
    if (tfm == null) return null;

    const size = SmileConstants.ferInputSize;
    const planeSize = size * size;
    final tensor = Float32List(3 * planeSize);
    final rOffset = 0;
    final gOffset = planeSize;
    final bOffset = 2 * planeSize;

    final det = tfm.a * tfm.a + tfm.b * tfm.b;
    final invDet = 1.0 / det;

    for (int v = 0; v < size; v++) {
      final dv = v - tfm.ty;
      final outRow = v * size;
      for (int u = 0; u < size; u++) {
        final du = u - tfm.tx;
        final sx = (tfm.a * du + tfm.b * dv) * invDet;
        final sy = (-tfm.b * du + tfm.a * dv) * invDet;

        double r = 0.0;
        double g = 0.0;
        double b = 0.0;

        if (sx >= 0.0 && sx <= srcW - 1 && sy >= 0.0 && sy <= srcH - 1) {
          final x0 = sx.floor();
          final y0 = sy.floor();
          final x1 = x0 + 1 < srcW ? x0 + 1 : x0;
          final y1 = y0 + 1 < srcH ? y0 + 1 : y0;
          final wx = sx - x0;
          final wy = sy - y0;

          final i00 = (y0 * srcW + x0) * 3;
          final i01 = (y0 * srcW + x1) * 3;
          final i10 = (y1 * srcW + x0) * 3;
          final i11 = (y1 * srcW + x1) * 3;

          final w00 = (1.0 - wx) * (1.0 - wy);
          final w01 = wx * (1.0 - wy);
          final w10 = (1.0 - wx) * wy;
          final w11 = wx * wy;

          r =
              rgbBytes[i00] * w00 +
              rgbBytes[i01] * w01 +
              rgbBytes[i10] * w10 +
              rgbBytes[i11] * w11;
          g =
              rgbBytes[i00 + 1] * w00 +
              rgbBytes[i01 + 1] * w01 +
              rgbBytes[i10 + 1] * w10 +
              rgbBytes[i11 + 1] * w11;
          b =
              rgbBytes[i00 + 2] * w00 +
              rgbBytes[i01 + 2] * w01 +
              rgbBytes[i10 + 2] * w10 +
              rgbBytes[i11 + 2] * w11;
        }

        final outIdx = outRow + u;
        tensor[rOffset + outIdx] = (r / 255.0 - 0.5) / 0.5;
        tensor[gOffset + outIdx] = (g / 255.0 - 0.5) / 0.5;
        tensor[bOffset + outIdx] = (b / 255.0 - 0.5) / 0.5;
      }
    }

    return tensor;
  }

  /// Exact port of `is_genuine_smile` from smile_detection.py.
  static SmileDecision evaluateGenuineSmile({
    required List<double> probs,
    required double happyEma,
    required double mouthWidthRatio,
    double minHappyProb = SmileConstants.defaultMinHappyProb,
    double maxSurprisedProb = SmileConstants.maxSurprisedProb,
    double mouthWidthMin = SmileConstants.mouthWidthMin,
  }) {
    if (probs.length < 7) {
      return SmileDecision.empty();
    }

    final happy = probs[SmileConstants.happyId];
    final surprised = probs[SmileConstants.surprisedId];

    int top = 0;
    for (int i = 1; i < probs.length; i++) {
      if (probs[i] > probs[top]) top = i;
    }
    final topName = SmileConstants.expressions[top];

    if (mouthWidthRatio < mouthWidthMin) {
      return SmileDecision(
        isGenuine: false,
        statusMessage: 'Smile wider',
        category: SmileStatusCategory.weakSmile,
        happyProb: happy,
        happyEma: happyEma,
        surprisedProb: surprised,
        topExpression: topName,
        probabilities: probs,
      );
    }

    if (surprised >= maxSurprisedProb || topName == 'surprised') {
      return SmileDecision(
        isGenuine: false,
        statusMessage: 'Mouth open - not a smile',
        category: SmileStatusCategory.mouthOpen,
        happyProb: happy,
        happyEma: happyEma,
        surprisedProb: surprised,
        topExpression: topName,
        probabilities: probs,
      );
    }

    if (topName == 'neutral') {
      return SmileDecision(
        isGenuine: false,
        statusMessage: 'Face locked - smile',
        category: SmileStatusCategory.neutral,
        happyProb: happy,
        happyEma: happyEma,
        surprisedProb: surprised,
        topExpression: topName,
        probabilities: probs,
      );
    }

    if (top != SmileConstants.happyId) {
      return SmileDecision(
        isGenuine: false,
        statusMessage: 'Not a smile',
        category: SmileStatusCategory.notSmile,
        happyProb: happy,
        happyEma: happyEma,
        surprisedProb: surprised,
        topExpression: topName,
        probabilities: probs,
      );
    }

    if (happy < minHappyProb || happyEma < minHappyProb - 0.08) {
      return SmileDecision(
        isGenuine: false,
        statusMessage: 'Smile a bit more',
        category: SmileStatusCategory.weakSmile,
        happyProb: happy,
        happyEma: happyEma,
        surprisedProb: surprised,
        topExpression: topName,
        probabilities: probs,
      );
    }

    return SmileDecision(
      isGenuine: true,
      statusMessage: 'Smile confirmed - hold',
      category: SmileStatusCategory.confirmed,
      happyProb: happy,
      happyEma: happyEma,
      surprisedProb: surprised,
      topExpression: topName,
      probabilities: probs,
    );
  }

  /// Converts Android YUV420 planes to an upright, optionally mirrored RGB buffer.
  static OrientedRgbImage yuv420ToOrientedRgb({
    required Uint8List yBytes,
    required Uint8List uBytes,
    required Uint8List vBytes,
    required int width,
    required int height,
    required int yRowStride,
    required int uvRowStride,
    required int uvPixelStride,
    required int rotationDegrees,
    required bool mirrorHorizontal,
  }) {
    final normalizedRot = ((rotationDegrees % 360) + 360) % 360;
    final swapAxes = normalizedRot == 90 || normalizedRot == 270;
    final outW = swapAxes ? height : width;
    final outH = swapAxes ? width : height;
    final rgb = Uint8List(outW * outH * 3);

    for (int y = 0; y < height; y++) {
      final yRow = y * yRowStride;
      final uvRow = (y >> 1) * uvRowStride;
      for (int x = 0; x < width; x++) {
        final yVal = yBytes[yRow + x] & 0xFF;
        final uvCol = (x >> 1) * uvPixelStride;
        final uVal = (uBytes[uvRow + uvCol] & 0xFF) - 128;
        final vVal = (vBytes[uvRow + uvCol] & 0xFF) - 128;

        final int r = (yVal + ((1436 * vVal) >> 10)).clamp(0, 255);
        final int g = (yVal - ((352 * uVal + 731 * vVal) >> 10)).clamp(0, 255);
        final int b = (yVal + ((1815 * uVal) >> 10)).clamp(0, 255);

        int ox;
        int oy;
        switch (normalizedRot) {
          case 90:
            ox = height - 1 - y;
            oy = x;
            break;
          case 180:
            ox = width - 1 - x;
            oy = height - 1 - y;
            break;
          case 270:
            ox = y;
            oy = width - 1 - x;
            break;
          default:
            ox = x;
            oy = y;
        }
        if (mirrorHorizontal) {
          ox = outW - 1 - ox;
        }
        final outIdx = (oy * outW + ox) * 3;
        rgb[outIdx] = r;
        rgb[outIdx + 1] = g;
        rgb[outIdx + 2] = b;
      }
    }

    return OrientedRgbImage(rgbBytes: rgb, width: outW, height: outH);
  }

  /// Converts iOS BGRA8888 plane to an upright, optionally mirrored RGB buffer.
  static OrientedRgbImage bgra8888ToOrientedRgb({
    required Uint8List bgraBytes,
    required int width,
    required int height,
    required int bytesPerRow,
    required int rotationDegrees,
    required bool mirrorHorizontal,
  }) {
    final normalizedRot = ((rotationDegrees % 360) + 360) % 360;
    final swapAxes = normalizedRot == 90 || normalizedRot == 270;
    final outW = swapAxes ? height : width;
    final outH = swapAxes ? width : height;
    final rgb = Uint8List(outW * outH * 3);

    for (int y = 0; y < height; y++) {
      final rowBase = y * bytesPerRow;
      for (int x = 0; x < width; x++) {
        final px = rowBase + x * 4;
        final b = bgraBytes[px];
        final g = bgraBytes[px + 1];
        final r = bgraBytes[px + 2];

        int ox;
        int oy;
        switch (normalizedRot) {
          case 90:
            ox = height - 1 - y;
            oy = x;
            break;
          case 180:
            ox = width - 1 - x;
            oy = height - 1 - y;
            break;
          case 270:
            ox = y;
            oy = width - 1 - x;
            break;
          default:
            ox = x;
            oy = y;
        }
        if (mirrorHorizontal) {
          ox = outW - 1 - ox;
        }
        final outIdx = (oy * outW + ox) * 3;
        rgb[outIdx] = r;
        rgb[outIdx + 1] = g;
        rgb[outIdx + 2] = b;
      }
    }

    return OrientedRgbImage(rgbBytes: rgb, width: outW, height: outH);
  }

  /// Fast sampled luma & gradient sharpness check for lighting and blur gating.
  /// Returns `(meanLuma, sharpness, isTooDark, isBlurry)`.
  static ({
    double meanLuma,
    double sharpness,
    bool isTooDark,
    bool isBlurry,
  }) computeFrameQuality(OrientedRgbImage image) {
    final w = image.width;
    final h = image.height;
    if (w < 16 || h < 16) {
      return (meanLuma: 128.0, sharpness: 20.0, isTooDark: false, isBlurry: false);
    }

    final rgb = image.rgbBytes;
    final stepX = math.max(4, w ~/ 40);
    final stepY = math.max(4, h ~/ 40);
    final startX = w ~/ 5;
    final endX = (w * 4) ~/ 5;
    final startY = h ~/ 5;
    final endY = (h * 4) ~/ 5;

    double lumaSum = 0.0;
    double gradSum = 0.0;
    int count = 0;

    for (int y = startY; y < endY - 2; y += stepY) {
      for (int x = startX; x < endX - 2; x += stepX) {
        final idx = (y * w + x) * 3;
        final rightIdx = (y * w + (x + 2)) * 3;
        final downIdx = ((y + 2) * w + x) * 3;
        final l = 0.299 * rgb[idx] + 0.587 * rgb[idx + 1] + 0.114 * rgb[idx + 2];
        final lr =
            0.299 * rgb[rightIdx] +
            0.587 * rgb[rightIdx + 1] +
            0.114 * rgb[rightIdx + 2];
        final ld =
            0.299 * rgb[downIdx] +
            0.587 * rgb[downIdx + 1] +
            0.114 * rgb[downIdx + 2];
        lumaSum += l;
        gradSum += (l - lr).abs() + (l - ld).abs();
        count++;
      }
    }

    if (count == 0) {
      return (meanLuma: 128.0, sharpness: 20.0, isTooDark: false, isBlurry: false);
    }

    final meanLuma = lumaSum / count;
    final sharpness = gradSum / count;
    return (
      meanLuma: meanLuma,
      sharpness: sharpness,
      isTooDark: meanLuma < 28.0,
      isBlurry: sharpness < 4.0,
    );
  }
}
