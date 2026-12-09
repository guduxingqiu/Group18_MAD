import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static Future<void>? _initialization;
  static bool get supportsDeviceAlerts =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> init() async {
    if (!supportsDeviceAlerts) return;
    try {
      await (_initialization ??= _initialize());
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  static Future<void> _initialize() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  static Future<void> showReportDecision(String body) => _plugin.show(
    id: 2,
    title: 'Report review update',
    body: body,
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        'report_reviews',
        'Report review updates',
        channelDescription: 'Approval and rejection updates for your reports',
        importance: Importance.high,
      ),
      iOS: DarwinNotificationDetails(),
    ),
  );

  static Future<void> showRedZoneAlert(String body) async {
    if (!supportsDeviceAlerts || _initialization == null) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'red_zone',
        'Red Zone alerts',
        channelDescription: 'Warnings when you are near a verified outbreak',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.show(
      id: 1,
      title: 'Red Zone warning',
      body: body,
      notificationDetails: details,
    );
  }
}
