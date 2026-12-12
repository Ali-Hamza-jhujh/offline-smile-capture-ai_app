import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.timestamp,
    required this.type,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final DateTime timestamp;

  /// `'ai'`, `'capture'`, `'gallery'`, or `'info'`.
  final String type;
  final bool isRead;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      subtitle: subtitle,
      timestamp: timestamp,
      type: type,
      isRead: isRead ?? this.isRead,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'timestamp': timestamp.toIso8601String(),
    'type': type,
    'isRead': isRead,
  };

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      timestamp:
          DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      type: json['type'] as String? ?? 'info',
      isRead: json['isRead'] as bool? ?? false,
    );
  }
}

class NotificationService extends ChangeNotifier {
  static const String _storageKey = 'app_notifications_v1';
  static const int _maxItems = 25;
  static const MethodChannel _nativeChannel = MethodChannel(
    'com.smilesnap.ai/notifications',
  );

  SharedPreferences? _prefs;
  final List<AppNotification> _items = <AppNotification>[];

  List<AppNotification> get items => List<AppNotification>.unmodifiable(_items);
  int get unreadCount => _items.where((n) => !n.isRead).length;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_storageKey);
    _items.clear();

    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        for (final entry in decoded) {
          _items.add(AppNotification.fromJson(entry as Map<String, dynamic>));
        }
      } catch (e) {
        debugPrint('Failed to parse notifications: $e');
      }
    }

    if (_items.isEmpty) {
      _items.add(
        AppNotification(
          id: 'welcome_ai',
          title: 'Offline AI Engine Ready',
          subtitle:
              'YuNet + MobileFaceNet are running 100% privately on your device.',
          timestamp: DateTime.now(),
          type: 'ai',
          isRead: false,
        ),
      );
      await _persist();
    }

    notifyListeners();
  }

  Future<void> requestOsPermission() async {
    try {
      await _nativeChannel.invokeMethod<bool>('requestPermission');
    } catch (_) {}
  }

  Future<void> addNotification({
    required String title,
    required String subtitle,
    String type = 'info',
    bool showSystemAlert = false,
  }) async {
    final now = DateTime.now();
    _items.insert(
      0,
      AppNotification(
        id: 'notif_${now.microsecondsSinceEpoch}',
        title: title,
        subtitle: subtitle,
        timestamp: now,
        type: type,
        isRead: false,
      ),
    );
    if (_items.length > _maxItems) {
      _items.removeRange(_maxItems, _items.length);
    }
    notifyListeners();
    await _persist();

    if (showSystemAlert) {
      try {
        await _nativeChannel.invokeMethod<bool>('showNotification', <String, String>{
          'title': title,
          'body': subtitle,
        });
      } catch (_) {}
    }
  }

  Future<void> notifyCapture({
    required int happyPercent,
    required bool autoCaptured,
  }) {
    return addNotification(
      title: autoCaptured ? 'Smile Auto-Captured!' : 'Photo Captured',
      subtitle:
          'Saved to My Gallery • $happyPercent% Happy expression detected.',
      type: 'capture',
      showSystemAlert: true,
    );
  }

  Future<void> notifySavedToGallery(int count) {
    if (count <= 0) return Future<void>.value();
    return addNotification(
      title: count == 1
          ? 'Saved to Device Gallery'
          : 'Saved $count Photos to Gallery',
      subtitle: 'Your smile moments are now backed up in your phone gallery.',
      type: 'gallery',
      showSystemAlert: true,
    );
  }

  Future<void> markAllRead() async {
    bool changed = false;
    for (int i = 0; i < _items.length; i++) {
      if (!_items[i].isRead) {
        _items[i] = _items[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (!changed) return;
    notifyListeners();
    await _persist();
  }

  Future<void> clearAll() async {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    final encoded = jsonEncode(_items.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }
}
