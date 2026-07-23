import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (kIsWeb) return; // flutter_local_notifications not supported on web
    if (_initialized) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings =
        InitializationSettings(android: androidInit, iOS: iosInit);
    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  Future<void> showSosNotification({
    required String userName,
    required double lat,
    required double lng,
    required String address,
  }) async {
    if (kIsWeb) return;
    await initialize();

    const androidDetails = AndroidNotificationDetails(
      'sos_channel',
      'SOS Alerts',
      channelDescription: 'Emergency SOS notifications',
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: true,
      color: Color(0xFFC2410C),
      enableLights: true,
      enableVibration: true,
      playSound: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    final body = '$userName needs help!\n'
        '📍 $address\n'
        '🗺️ https://maps.google.com/?q=$lat,$lng';

    try {
      await _plugin.show(
        0,
        '🆘 EMERGENCY ALERT — $userName',
        body,
        details,
      );
    } catch (e) {
      debugPrint('Notification error: $e');
    }
  }

  Future<void> showCountdownNotification(int secondsLeft) async {
    if (kIsWeb) return;
    await initialize();

    const androidDetails = AndroidNotificationDetails(
      'countdown_channel',
      'SOS Countdown',
      channelDescription: 'SOS countdown timer notifications',
      importance: Importance.high,
      priority: Priority.high,
      onlyAlertOnce: true,
    );

    const details = NotificationDetails(android: androidDetails);

    try {
      await _plugin.show(
        1,
        '⚠️ Emergency Countdown',
        'Sending SOS in $secondsLeft seconds… Tap "I\'m Safe" to cancel.',
        details,
      );
    } catch (e) {
      debugPrint('Countdown notification error: $e');
    }
  }

  Future<void> cancelAll() async {
    if (kIsWeb) return;
    if (!_initialized) return;
    await _plugin.cancelAll();
  }
}
