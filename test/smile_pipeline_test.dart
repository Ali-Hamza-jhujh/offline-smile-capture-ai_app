import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:smile_capture/core/app_localizations.dart';
import 'package:smile_capture/core/smile_constants.dart';
import 'package:smile_capture/models/app_settings.dart';
import 'package:smile_capture/models/smile_detection_result.dart';
import 'package:smile_capture/services/yunet_fer_math.dart';

void main() {
  group('AppSettings parity with Detection_Spec_Sheet', () {
    test('default sensitivity 0.70 maps to MIN_HAPPY_PROB = 0.58', () {
      const settings = AppSettings();
      expect(settings.minHappyProb, closeTo(0.58, 1e-6));
      expect(settings.requiredHoldFrames, equals(10));
    });

    test('localization supports all 8 languages cleanly', () {
      for (final lang in AppLanguage.values) {
        final s = AppStrings.forLanguage(lang);
        expect(s.t('settings'), isNotEmpty);
        expect(s.t('open_camera'), isNotEmpty);
      }
    });
  });

  group('YuNetFerMath.softmax', () {
    test('normalizes logits to sum to 1.0', () {
      final probs = YuNetFerMath.softmax(<double>[1.0, 2.0, 5.0, 0.5]);
      final sum = probs.fold<double>(0.0, (a, b) => a + b);
      expect(sum, closeTo(1.0, 1e-9));
      expect(probs[2], greaterThan(probs[1]));
    });
  });

  group('SimilarityTransform', () {
    test('recovers exact rotated + scaled landmark alignment', () {
      const angle = 0.25;
      const scale = 1.8;
      const tx = 140.0;
      const ty = 80.0;
      final cosA = math.cos(angle) * scale;
      final sinA = math.sin(angle) * scale;

      // Apply forward transform from stdPoints to simulated camera landmarks
      final src = SmileConstants.stdPoints.map((p) {
        return Offset(
          cosA * p.dx - sinA * p.dy + tx,
          sinA * p.dx + cosA * p.dy + ty,
        );
      }).toList();

      final tfm = SimilarityTransform.estimate(src, SmileConstants.stdPoints);
      expect(tfm, isNotNull);

      for (int i = 0; i < src.length; i++) {
        final mappedX = tfm!.a * src[i].dx - tfm.b * src[i].dy + tfm.tx;
        final mappedY = tfm.b * src[i].dx + tfm.a * src[i].dy + tfm.ty;
        expect(mappedX, closeTo(SmileConstants.stdPoints[i].dx, 1e-6));
        expect(mappedY, closeTo(SmileConstants.stdPoints[i].dy, 1e-6));
      }
    });

    test('returns null for degenerate collinear/identical landmarks', () {
      final zeroPts = List<Offset>.filled(5, const Offset(10, 10));
      expect(
        SimilarityTransform.estimate(zeroPts, SmileConstants.stdPoints),
        isNull,
      );
    });
  });

  group('YuNetFerMath.evaluateGenuineSmile', () {
    test('rejects narrow mouth width ratio', () {
      final res = YuNetFerMath.evaluateGenuineSmile(
        probs: <double>[0.01, 0.01, 0.01, 0.90, 0.05, 0.01, 0.01],
        happyEma: 0.90,
        mouthWidthRatio: 0.20,
      );
      expect(res.isGenuine, isFalse);
      expect(res.statusMessage, equals('Smile wider'));
    });

    test('rejects open-mouth surprise above threshold', () {
      final res = YuNetFerMath.evaluateGenuineSmile(
        probs: <double>[0.01, 0.01, 0.01, 0.70, 0.03, 0.02, 0.22],
        happyEma: 0.70,
        mouthWidthRatio: 0.35,
      );
      expect(res.isGenuine, isFalse);
      expect(res.statusMessage, equals('Mouth open - not a smile'));
    });

    test('rejects neutral top class', () {
      final res = YuNetFerMath.evaluateGenuineSmile(
        probs: <double>[0.01, 0.01, 0.01, 0.20, 0.75, 0.01, 0.01],
        happyEma: 0.30,
        mouthWidthRatio: 0.32,
      );
      expect(res.isGenuine, isFalse);
      expect(res.statusMessage, equals('Face locked - smile'));
    });

    test('rejects weak happy below MIN_HAPPY_PROB', () {
      final res = YuNetFerMath.evaluateGenuineSmile(
        probs: <double>[0.05, 0.02, 0.03, 0.52, 0.35, 0.02, 0.01],
        happyEma: 0.52,
        mouthWidthRatio: 0.35,
      );
      expect(res.isGenuine, isFalse);
      expect(res.statusMessage, equals('Smile a bit more'));
    });

    test('accepts genuine smile passing all gates', () {
      final res = YuNetFerMath.evaluateGenuineSmile(
        probs: <double>[0.01, 0.01, 0.01, 0.85, 0.08, 0.02, 0.02],
        happyEma: 0.78,
        mouthWidthRatio: 0.38,
      );
      expect(res.isGenuine, isTrue);
      expect(res.statusMessage, equals('Smile confirmed - hold'));
      expect(res.category, equals(SmileStatusCategory.confirmed));
    });
  });

  group('YuNetFerMath.decodeYuNetLargestFace', () {
    test('decodes synthetic detection and picks largest face after NMS', () {
      const size = 640;
      const cols8 = size ~/ 8;
      const cols16 = size ~/ 16;
      const cols32 = size ~/ 32;

      final cls8 = List<double>.filled(cols8 * cols8, 0.0);
      final obj8 = List<double>.filled(cols8 * cols8, 0.0);
      final bbox8 = List<double>.filled(cols8 * cols8 * 4, 0.0);
      final kps8 = List<double>.filled(cols8 * cols8 * 10, 0.0);

      // Cell (r=10, c=12) at stride 8 -> center (96, 80)
      const idx = 10 * cols8 + 12;
      cls8[idx] = 0.90;
      obj8[idx] = 0.90;
      bbox8[idx * 4 + 0] = 0.0;
      bbox8[idx * 4 + 1] = 0.0;
      bbox8[idx * 4 + 2] = math.log(12.0); // bw = 96
      bbox8[idx * 4 + 3] = math.log(15.0); // bh = 120
      kps8[idx * 10 + 6] = -2.0; // mouth left dx
      kps8[idx * 10 + 8] = 2.0; // mouth right dx

      final outputs = <String, List<double>>{
        'cls_8': cls8,
        'obj_8': obj8,
        'bbox_8': bbox8,
        'kps_8': kps8,
        'cls_16': List<double>.filled(cols16 * cols16, 0.0),
        'obj_16': List<double>.filled(cols16 * cols16, 0.0),
        'bbox_16': List<double>.filled(cols16 * cols16 * 4, 0.0),
        'kps_16': List<double>.filled(cols16 * cols16 * 10, 0.0),
        'cls_32': List<double>.filled(cols32 * cols32, 0.0),
        'obj_32': List<double>.filled(cols32 * cols32, 0.0),
        'bbox_32': List<double>.filled(cols32 * cols32 * 4, 0.0),
        'kps_32': List<double>.filled(cols32 * cols32 * 10, 0.0),
      };

      final face = YuNetFerMath.decodeYuNetLargestFace(
        outputs: outputs,
        scale: 1.0,
      );
      expect(face, isNotNull);
      expect(face!.boundingBox.width, closeTo(96.0, 1e-4));
      expect(face.boundingBox.height, closeTo(120.0, 1e-4));
      expect(face.score, closeTo(0.90, 1e-4));
      expect(face.mouthWidthRatio, closeTo(32.0 / 96.0, 1e-4));
    });
  });

  group('YuNetFerMath.buildFerInputTensor', () {
    test('produces 1x3x112x112 NCHW tensor in [-1, 1]', () {
      final rgb = Uint8List.fromList(List<int>.filled(200 * 200 * 3, 255));
      final tensor = YuNetFerMath.buildFerInputTensor(
        rgb,
        200,
        200,
        SmileConstants.stdPoints,
      );
      expect(tensor, isNotNull);
      expect(tensor!.length, equals(3 * 112 * 112));
      // Center of aligned template should map to pixel value 255 -> +1.0
      final centerIdx = 56 * 112 + 56;
      expect(tensor[centerIdx], closeTo(1.0, 1e-4));
    });
  });

  group('Quality gate & AppSettings extensions', () {
    test('computeFrameQuality flags dark flat images and passes sharp lit images', () {
      final dark = OrientedRgbImage(
        rgbBytes: Uint8List.fromList(List<int>.filled(64 * 64 * 3, 5)),
        width: 64,
        height: 64,
      );
      final qDark = YuNetFerMath.computeFrameQuality(dark);
      expect(qDark.isTooDark, isTrue);
      expect(qDark.isBlurry, isTrue);

      final sharpBytes = Uint8List(64 * 64 * 3);
      for (int y = 0; y < 64; y++) {
        for (int x = 0; x < 64; x++) {
          final v = ((x + y) % 4 == 0) ? 220 : 120;
          final i = (y * 64 + x) * 3;
          sharpBytes[i] = v;
          sharpBytes[i + 1] = v;
          sharpBytes[i + 2] = v;
        }
      }
      final qSharp = YuNetFerMath.computeFrameQuality(
        OrientedRgbImage(rgbBytes: sharpBytes, width: 64, height: 64),
      );
      expect(qSharp.isTooDark, isFalse);
      expect(qSharp.isBlurry, isFalse);
    });

    test('AppSettings tracks showAiHud and galleryPin cleanly', () {
      const s = AppSettings();
      expect(s.showAiHud, isFalse);
      expect(s.isGalleryLocked, isFalse);

      final locked = s.copyWith(showAiHud: true, galleryPin: '2468');
      expect(locked.showAiHud, isTrue);
      expect(locked.isGalleryLocked, isTrue);
      expect(locked.galleryPin, equals('2468'));

      final unlocked = locked.copyWith(clearGalleryPin: true);
      expect(unlocked.isGalleryLocked, isFalse);
      expect(unlocked.galleryPin, isNull);
    });
  });
}
