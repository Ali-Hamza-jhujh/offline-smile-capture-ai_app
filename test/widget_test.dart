import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smile_capture/core/app_theme.dart';
import 'package:smile_capture/models/smile_detection_result.dart';
import 'package:smile_capture/screens/home_screen.dart';
import 'package:smile_capture/services/app_services.dart';
import 'package:smile_capture/services/photo_storage_service.dart';
import 'package:smile_capture/services/settings_service.dart';
import 'package:smile_capture/services/smile_ai_service.dart';
import 'package:smile_capture/widgets/smile_status_pill.dart';

void main() {
  testWidgets('HomeScreen renders Cupertino primary actions', (
    WidgetTester tester,
  ) async {
    final services = AppServices(
      ai: SmileAiService(),
      settings: SettingsService(),
      storage: PhotoStorageService(),
    );

    await tester.pumpWidget(
      AppServicesScope(
        services: services,
        child: CupertinoApp(
          theme: AppTheme.cupertinoTheme,
          home: HomeScreen(
            onOpenGallery: () {},
            onOpenSettings: () {},
          ),
        ),
      ),
    );

    expect(find.text('Smile Detection'), findsOneWidget);
    expect(find.text('Smile Detection AI'), findsOneWidget);
    expect(find.text('Open Camera'), findsOneWidget);
    expect(find.text('My Gallery'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('SmileStatusPill shows confirmed smile progress', (
    WidgetTester tester,
  ) async {
    const result = FrameAnalysisResult(
      face: null,
      decision: SmileDecision(
        isGenuine: true,
        statusMessage: 'Smile confirmed - hold',
        category: SmileStatusCategory.confirmed,
        happyProb: 0.84,
        happyEma: 0.79,
        surprisedProb: 0.02,
        topExpression: 'happy',
        probabilities: <double>[0.01, 0.01, 0.01, 0.84, 0.10, 0.01, 0.02],
      ),
      holdCount: 6,
      requiredFrames: 10,
      inCooldown: false,
      cooldownRemaining: 0.0,
      imageWidth: 480,
      imageHeight: 640,
      isFrontCamera: true,
    );

    await tester.pumpWidget(
      const CupertinoApp(
        home: CupertinoPageScaffold(
          child: Center(
            child: SmileStatusPill(
              result: result,
              autoCaptureEnabled: true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Smiling! Hold 6/10'), findsOneWidget);
    expect(find.text('79%'), findsOneWidget);
  });
}
