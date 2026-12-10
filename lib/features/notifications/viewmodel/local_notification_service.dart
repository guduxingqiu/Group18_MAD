import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/constants/app_strings.dart';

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
    const android = AndroidInitializationSettings('ic_notification');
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

  static Future<void> showReportDecision(
    String body, {
    required String language,
  }) => _plugin.show(
    id: 2,
    title: trForLanguage(language, 'Report review update'),
    body: body,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        'report_reviews',
        trForLanguage(language, 'Report review updates'),
        channelDescription: trForLanguage(
          language,
          'Approval and rejection updates for your reports',
        ),
        importance: Importance.high,
      ),
      iOS: DarwinNotificationDetails(),
    ),
  );

  static Future<void> showRedZoneAlert(
    int count, {
    required String language,
  }) async {
    if (!supportsDeviceAlerts || _initialization == null) return;
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'red_zone',
        trForLanguage(language, 'Red Zone alerts'),
        channelDescription: trForLanguage(
          language,
          'Warnings when you are near a verified outbreak',
        ),
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.show(
      id: 1,
      title: trForLanguage(language, 'Red Zone warning'),
      body: trForLanguage(
        language,
        '{count} verified case(s) reported within 1 km of your location. Take precautions and avoid stagnant water or crowded areas.',
        {'count': count},
      ),
      notificationDetails: details,
    );
  }
}
