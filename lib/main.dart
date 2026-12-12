import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'core/app_theme.dart';
import 'screens/splash_screen.dart';
import 'services/app_services.dart';
import 'services/photo_storage_service.dart';
import 'services/settings_service.dart';
import 'services/smile_ai_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);

  final services = AppServices(
    ai: SmileAiService(),
    settings: SettingsService(),
    storage: PhotoStorageService(),
  );
  await services.settings.initialize();

  runApp(SmileCaptureApp(services: services));
}

class SmileCaptureApp extends StatelessWidget {
  const SmileCaptureApp({
    super.key,
    required this.services,
  });

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return AppServicesScope(
      services: services,
      child: AnimatedBuilder(
        animation: services.settings,
        builder: (context, _) {
          final isRtl = services.settings.settings.language.isRtl;
          return CupertinoApp(
            title: 'SmileSnap AI',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.cupertinoTheme,
            scrollBehavior: const _IosScrollBehavior(),
            builder: (context, child) => Directionality(
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            ),
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}

class _IosScrollBehavior extends CupertinoScrollBehavior {
  const _IosScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    );
  }
}
