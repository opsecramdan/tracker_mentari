import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (kIsWeb || _initialized) return;

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (details) {},
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    _initialized = true;
  }

  AndroidNotificationDetails get _defaultChannel => AndroidNotificationDetails(
    'mentari_reminder',
    'Reminder Mentari',
    channelDescription: 'Reminder aktivitas Mentari UNPAM',
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
    vibrationPattern: Int64List.fromList([0, 500, 200, 500]),
    icon: '@mipmap/ic_launcher',
  );

  AndroidNotificationDetails get _alarmChannel => AndroidNotificationDetails(
    'mentari_alarm',
    'Alarm Mentari',
    channelDescription: 'Alarm pengingat aktivitas Mentari UNPAM',
    importance: Importance.max,
    priority: Priority.max,
    playSound: true,
    enableVibration: true,
    vibrationPattern: Int64List.fromList([0, 1000, 500, 1000, 500, 1000]),
    fullScreenIntent: true,
    icon: '@mipmap/ic_launcher',
    ticker: 'Reminder Mentari UNPAM',
  );

  Future<void> showReminderNotification({
    required int id,
    required String title,
    required String body,
    bool isAlarm = false,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) await init();

    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(android: isAlarm ? _alarmChannel : _defaultChannel),
    );
  }

  Future<void> showIncompleteMeetingNotification({
    required String courseName,
    required int incompleteMeetings,
    required int notifId,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) await init();

    await _plugin.show(
      notifId,
      '📚 $courseName',
      '$incompleteMeetings pertemuan belum selesai! Yuk segera kerjakan aktivitas Mentari.',
      NotificationDetails(android: _alarmChannel),
    );
  }

  Future<void> showDailySummaryNotification({
    required int totalIncomplete,
    required int totalCourses,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) await init();

    await _plugin.show(
      0,
      '🔔 Reminder Mentari UNPAM',
      'Kamu masih punya $totalIncomplete pertemuan belum selesai di $totalCourses mata kuliah. Jangan lupa!',
      NotificationDetails(android: _alarmChannel),
    );
  }

  Future<void> cancelAll() async {
    if (kIsWeb) return;
    await _plugin.cancelAll();
  }

  Future<void> cancel(int id) async {
    if (kIsWeb) return;
    await _plugin.cancel(id);
  }

  Future<void> setReminderEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('reminderEnabled', enabled);
  }

  Future<bool> isReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('reminderEnabled') ?? true;
  }

  Future<void> setReminderHour(int hour) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('reminderHour', hour);
  }

  Future<int> getReminderHour() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('reminderHour') ?? 8;
  }
}
