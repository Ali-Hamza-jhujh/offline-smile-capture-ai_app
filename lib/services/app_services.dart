import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';

import 'notification_service.dart';
import 'photo_storage_service.dart';
import 'settings_service.dart';
import 'smile_ai_service.dart';

class AppServices {
  AppServices({
    required this.ai,
    required this.settings,
    required this.storage,
    NotificationService? notifications,
  }) : notifications = notifications ?? NotificationService();

  final SmileAiService ai;
  final SettingsService settings;
  final PhotoStorageService storage;
  final NotificationService notifications;
  List<CameraDescription> cachedCameras = <CameraDescription>[];

  Future<List<CameraDescription>> getCameras() async {
    if (cachedCameras.isNotEmpty) return cachedCameras;
    cachedCameras = await availableCameras();
    return cachedCameras;
  }

  Future<void> initializeAll() async {
    await settings.initialize();
    await storage.initialize();
    await notifications.initialize();
    try {
      cachedCameras = await availableCameras();
    } catch (_) {}
    await ai.initialize();
  }
}

class AppServicesScope extends InheritedWidget {
  const AppServicesScope({
    super.key,
    required this.services,
    required super.child,
  });

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppServicesScope>();
    assert(scope != null, 'AppServicesScope not found in widget tree');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppServicesScope oldWidget) {
    return services != oldWidget.services;
  }
}
