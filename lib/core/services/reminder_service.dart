
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../../data/models/task_item.dart';

class ReminderService {
  ReminderService._();

  static final ReminderService instance = ReminderService._();

  static const _channel = MethodChannel('com.rosenote.rose_note/device');

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;

  Future<void> initialize() async {
    if (_ready) return;

    tzdata.initializeTimeZones();

    try {
      final zone =
          await _channel.invokeMethod<String>('getLocalTimezone');

      if (zone != null && zone.isNotEmpty) {
        tz.setLocalLocation(tz.getLocation(zone));
      }
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    try {
      const android =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const settings = InitializationSettings(android: android);

      await _plugin.initialize(settings);

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.requestExactAlarmsPermission();
    } catch (_) {
      // Notification permissions/services vary by Android release.
      // Core notes remain usable if notifications are unavailable.
    } finally {
      _ready = true;
    }
  }

  int _id(String taskId, String suffix) {
    return int.parse(
      sha256
          .convert(utf8.encode('$taskId:$suffix'))
          .toString()
          .substring(0, 7),
      radix: 16,
    );
  }

  Future<void> scheduleTask(TaskItem task) async {
    try {
      await initialize();
      await cancelTask(task.id);

      if (!task.reminderEnabled ||
          task.isDone ||
          task.dueAt == null) {
        return;
      }

      final due =
          DateTime.fromMillisecondsSinceEpoch(task.dueAt!);

      final now = DateTime.now();

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'rose_note_tasks',
          'یادآوری وظایف',
          channelDescription:
              'اعلان‌های زمان‌بندی‌شده وظایف',
          importance: Importance.max,
          priority: Priority.high,
          enableVibration: true,
        ),
      );

      final before = due.subtract(
        Duration(minutes: task.reminderBeforeMinutes),
      );

      // Reminder before the due time.
      if (before.isAfter(now)) {
        await _plugin.zonedSchedule(
          _id(task.id, 'before'),
          'یادآوری نزدیک است',
          task.title,
          tz.TZDateTime.from(before, tz.local),
          details,
          androidScheduleMode:
              AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: task.id,
        );
      }

      // Reminder exactly at the due time.
      if (due.isAfter(now)) {
        await _plugin.zonedSchedule(
          _id(task.id, 'due'),
          'موعد انجام کار',
          task.title,
          tz.TZDateTime.from(due, tz.local),
          details,
          androidScheduleMode:
              AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: task.id,
        );
      }
    } catch (_) {
      // A reminder failure must not block saving or completing a task.
    }
  }

  Future<void> cancelTask(String taskId) async {
    try {
      await initialize();

      await _plugin.cancel(_id(taskId, 'before'));
      await _plugin.cancel(_id(taskId, 'due'));
    } catch (_) {}
  }
}
