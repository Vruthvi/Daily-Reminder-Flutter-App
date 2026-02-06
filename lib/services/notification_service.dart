import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/services.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';
import '../models/reminder_model.dart';
import '../models/habit_model.dart';
import '../services/storage_service.dart';

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  WidgetsFlutterBinding.ensureInitialized();
  NotificationService.handleBackgroundNotificationResponse(response);
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  static bool _notificationsScheduled = false;
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  final StreamController<NotificationResponse> _notificationResponseController =
      StreamController<NotificationResponse>.broadcast();

  Stream<NotificationResponse> get notificationResponseStream =>
      _notificationResponseController.stream;

  final StreamController<void> _dataChangedController =
      StreamController<void>.broadcast();

  Stream<void> get dataChangedStream => _dataChangedController.stream;

  // ID ranges
  static const int _habitIdStart = 1000;
  static const int _reminderIdStart = 0;
  static const int _snoozeIdStart = 5000;
  static const int _repeatIdStart = 200000;

  static const MethodChannel _timezoneChannel = MethodChannel(
    'remainder_nst/timezone',
  );

  static const MethodChannel _serviceChannel = MethodChannel(
    'remainder_nst/service',
  );

  Future<void> initialize() async {
    tz.initializeTimeZones();
    await _configureLocalTimezone();

    // Initialization Settings
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _flutterLocalNotificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    await _createNotificationChannels();

    await _handleBootCompletion();
  }

  static Future<void> handleBackgroundNotificationResponse(
    NotificationResponse response,
  ) async {
    try {
      final payload = response.payload;
      if (payload == null) return;
      final parts = payload.split('|');
      if (parts.isEmpty) return;

      if (parts[0] == 'reminder' && parts.length >= 2) {
        final reminderId = parts[1];
        if (response.actionId == 'mark_done') {
          final storage = StorageService();
          final reminders = await storage.getReminders();
          final index = reminders.indexWhere((r) => r.id == reminderId);
          if (index == -1) return;
          final reminder = reminders[index];
          if (reminder.isCompleted) return;
          reminders[index] = reminder.copyWith(
            isCompleted: true,
            completedAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
          await storage.saveReminders(reminders);
        }
      }
    } catch (_) {}
  }

  Future<void> _configureLocalTimezone() async {
    try {
      final timezoneName = await _timezoneChannel.invokeMethod<String>(
        'getLocalTimezone',
      );
      if (timezoneName == null || timezoneName.trim().isEmpty) return;
      tz.setLocalLocation(tz.getLocation(timezoneName));
      debugPrint('Local timezone set to $timezoneName');
    } catch (e) {
      debugPrint('Failed to configure local timezone: $e');
    }
  }

  Future<void> _handleBootCompletion() async {
    try {
      final wasBootCompleted = await _timezoneChannel.invokeMethod<bool>(
        'wasBootCompleted',
      );
      if (wasBootCompleted == true) {
        debugPrint('Boot completion detected, rescheduling all notifications');
        await forceRescheduleAllNotifications();

        final storage = StorageService();
        final reminders = await storage.getReminders();
        final habits = await storage.getHabits();

        await scheduleAllReminderNotifications(
          reminders,
          forceReschedule: true,
        );
        await scheduleAllHabitNotifications(habits, forceReschedule: true);

        debugPrint(
          'Rescheduled ${reminders.length} reminders and ${habits.length} habits',
        );
      }
    } catch (e) {
      debugPrint('Failed to handle boot completion: $e');
    }
  }

  Future<void> _createNotificationChannels() async {
    if (!Platform.isAndroid) return;

    const remindersChannel = AndroidNotificationChannel(
      'reminders',
      'Reminders',
      description: 'Reminder notifications',
      importance: Importance.high,
    );

    const habitsChannel = AndroidNotificationChannel(
      'habits',
      'Habits',
      description: 'Habit tracking notifications',
      importance: Importance.defaultImportance,
    );

    final androidPlugin = _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidPlugin?.createNotificationChannel(remindersChannel);
    await androidPlugin?.createNotificationChannel(habitsChannel);
  }

  void _onNotificationTapped(NotificationResponse response) {
    if (response.payload != null) {
      final parts = response.payload!.split('|');
      if (parts.isNotEmpty && parts[0] == 'reminder' && parts.length >= 2) {
        final reminderId = parts[1];
        _handleReminderNotificationAction(
          response: response,
          reminderId: reminderId,
        );
        return;
      }

      if (response.actionId != null &&
          parts.length == 2 &&
          parts[0] == 'snooze') {
        final originalId = int.tryParse(parts[1]) ?? 0;
        handleSnoozeAction(response.actionId!, originalId);
        return;
      }
    }

    _notificationResponseController.add(response);
  }

  NotificationDetails _reminderNotificationDetails() =>
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'reminders',
          'Reminders',
          channelDescription: 'Reminder notifications',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFF026873),
          visibility: NotificationVisibility.public,
          category: AndroidNotificationCategory.reminder,
          actions: [
            AndroidNotificationAction(
              'snooze_5',
              'Snooze 5 min',
              showsUserInterface: true,
              cancelNotification: true,
            ),
            AndroidNotificationAction(
              'snooze_15',
              'Snooze 15 min',
              showsUserInterface: true,
              cancelNotification: true,
            ),
            AndroidNotificationAction(
              'mark_done',
              'Mark done',
              showsUserInterface: true,
              cancelNotification: true,
            ),
            AndroidNotificationAction(
              'dismiss',
              'Dismiss',
              showsUserInterface: false,
              cancelNotification: true,
            ),
          ],
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          categoryIdentifier: 'REMINDER_CATEGORY',
        ),
      );

  int _stableId(String value) {
    const int fnvOffset = 0x811c9dc5;
    const int fnvPrime = 0x01000193;
    var hash = fnvOffset;
    for (final codeUnit in value.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * fnvPrime) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }

  int _reminderBaseNotificationId(String reminderId) {
    return _reminderIdStart + (_stableId(reminderId) % 100000);
  }

  Future<void> _handleReminderNotificationAction({
    required NotificationResponse response,
    required String reminderId,
  }) async {
    switch (response.actionId) {
      case 'snooze_5':
        await _snoozeReminder(reminderId: reminderId, snoozeMinutes: 5);
        return;
      case 'snooze_15':
        await _snoozeReminder(reminderId: reminderId, snoozeMinutes: 15);
        return;
      case 'mark_done':
        await _markReminderDone(reminderId);
        return;
      case 'dismiss':
        return;
      default:
        _notificationResponseController.add(response);
    }
  }

  Future<void> _snoozeReminder({
    required String reminderId,
    required int snoozeMinutes,
  }) async {
    final storage = StorageService();
    final reminders = await storage.getReminders();
    final reminder = reminders.cast<Reminder?>().firstWhere(
      (r) => r?.id == reminderId,
      orElse: () => null,
    );
    if (reminder == null) return;

    final baseId = _reminderBaseNotificationId(reminderId);
    final snoozeUntil = DateTime.now().add(Duration(minutes: snoozeMinutes));

    await cancelReminderNotificationChain(reminderId: reminderId);

    // Persist snooze-until for UI display (without changing the original dateTime).
    final idx = reminders.indexWhere((r) => r.id == reminderId);
    if (idx != -1) {
      final current = reminders[idx];
      final meta = Map<String, dynamic>.from(current.meta);
      meta['snoozedUntil'] = snoozeUntil.toIso8601String();
      meta['snoozeMinutes'] = snoozeMinutes;
      reminders[idx] = current.copyWith(meta: meta, updatedAt: DateTime.now());
      await storage.saveReminders(reminders);
      _dataChangedController.add(null);
    }

    await _flutterLocalNotificationsPlugin.zonedSchedule(
      baseId,
      'Snoozed: ${reminder.title}',
      '${reminder.description ?? ''}\n(Snoozed for $snoozeMinutes minutes)',
      tz.TZDateTime.from(snoozeUntil, tz.local),
      _reminderNotificationDetails(),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'reminder|$reminderId',
    );

    await _scheduleRepeatAlertsIfNeeded(
      reminder.copyWith(dateTime: snoozeUntil),
    );
  }

  Future<void> _markReminderDone(String reminderId) async {
    final storage = StorageService();
    final reminders = await storage.getReminders();
    final index = reminders.indexWhere((r) => r.id == reminderId);
    if (index == -1) return;

    final reminder = reminders[index];
    if (reminder.isCompleted) return;

    final updatedMeta = Map<String, dynamic>.from(reminder.meta);
    updatedMeta.remove('snoozedUntil');
    updatedMeta.remove('snoozeMinutes');

    final updated = reminder.copyWith(
      isCompleted: true,
      completedAt: DateTime.now(),
      meta: updatedMeta,
      updatedAt: DateTime.now(),
    );
    reminders[index] = updated;
    await storage.saveReminders(reminders);
    await cancelReminderNotificationChain(reminderId: reminderId);
    _dataChangedController.add(null);
  }

  NotificationDetails _habitNotificationDetails() => const NotificationDetails(
    android: AndroidNotificationDetails(
      'habits',
      'Habits',
      channelDescription: 'Habit tracking notifications',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
      color: Color(0xFFF2A71B),
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  Future<void> startForegroundService() async {
    if (!Platform.isAndroid) return;

    try {
      await _serviceChannel.invokeMethod('startService');
      debugPrint('Foreground service started');
    } catch (e) {
      debugPrint('Failed to start foreground service: $e');
    }
  }

  Future<void> stopForegroundService() async {
    if (!Platform.isAndroid) return;

    try {
      await _serviceChannel.invokeMethod('stopService');
      debugPrint('Foreground service stopped');
    } catch (e) {
      debugPrint('Failed to stop foreground service: $e');
    }
  }

  Future<bool> hasPermission() async {
    if (Platform.isIOS) {
      final result = await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return result ?? false;
    } else if (Platform.isAndroid) {
      final androidPlugin = _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final result = await androidPlugin?.areNotificationsEnabled();
      return result ?? false;
    }
    return false;
  }

  Future<void> requestPermission() async {
    if (Platform.isAndroid) {
      var status = await Permission.notification.status;
      if (status.isDenied) {
        status = await Permission.notification.request();
        if (status.isPermanentlyDenied) {
          await openAppSettings();
          return;
        }
      }

      try {
        final alarmStatus = await Permission.scheduleExactAlarm.status;
        if (alarmStatus.isDenied) {
          final newStatus = await Permission.scheduleExactAlarm.request();
          if (newStatus.isPermanentlyDenied) {
            await _showExactAlarmDialog();
            return;
          }
        }
      } catch (e) {
        debugPrint('Error requesting exact alarm permission: $e');
      }

      try {
        final batteryStatus =
            await Permission.ignoreBatteryOptimizations.status;
        if (batteryStatus.isDenied) {
          final newStatus = await Permission.ignoreBatteryOptimizations
              .request();
          if (newStatus.isPermanentlyDenied) {
            await _showBatteryOptimizationDialog();
            return;
          }
        }
      } catch (e) {
        debugPrint('Error requesting battery optimization permission: $e');
      }
    }

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  Future<void> _showExactAlarmDialog() async {
    debugPrint('Please enable exact alarm permission in settings');
  }

  Future<void> _showBatteryOptimizationDialog() async {
    debugPrint('Please disable battery optimization for this app');
  }

  Future<void> scheduleReminderNotification({
    required Reminder reminder,
  }) async {
    if (!await hasPermission()) await requestPermission();

    var adjustedTime = reminder.dateTime;
    if (adjustedTime.isBefore(DateTime.now())) {
      adjustedTime = adjustedTime.add(const Duration(minutes: 1));
      debugPrint('Reminder time was in past, adjusted to $adjustedTime');
    }

    final tzScheduledTime = tz.TZDateTime.from(adjustedTime, tz.local);
    final baseId = _reminderBaseNotificationId(reminder.id);
    final payload = 'reminder|${reminder.id}';
    final (notifTitle, notifBody) = _formatReminderNotification(reminder);

    try {
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        baseId,
        notifTitle,
        notifBody,
        tzScheduledTime,
        _reminderNotificationDetails(),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );
      debugPrint(
        'Scheduled reminder "${reminder.title}" at ${reminder.dateTime} (EXACT)',
      );
    } catch (e) {
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        baseId,
        notifTitle,
        notifBody,
        tzScheduledTime,
        _reminderNotificationDetails(),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        androidScheduleMode: AndroidScheduleMode.inexact,
        payload: payload,
      );
      debugPrint(
        'Scheduled reminder "${reminder.title}" at ${reminder.dateTime} (INEXACT - fallback)',
      );
    }

    await _scheduleRepeatAlertsIfNeeded(reminder);
  }

  (String, String?) _formatReminderNotification(Reminder reminder) {
    final type = reminder.type;
    final line1 = (reminder.meta['line1'] ?? '').toString().trim();
    final line2 = (reminder.meta['line2'] ?? '').toString().trim();

    if (type == ReminderType.general) {
      return (reminder.title, reminder.description);
    }

    String typeLabel = type.name.replaceAllMapped(
      RegExp(r'([a-z])([A-Z])'),
      (m) => '${m[1]} ${m[2]}',
    );
    typeLabel = typeLabel.isEmpty
        ? 'Reminder'
        : typeLabel[0].toUpperCase() + typeLabel.substring(1);

    final title = line1.isNotEmpty
        ? '$typeLabel: $line1'
        : '$typeLabel: ${reminder.title}';

    final bodyParts = <String>[];
    if (line2.isNotEmpty) bodyParts.add(line2);
    if (reminder.description != null &&
        reminder.description!.trim().isNotEmpty) {
      bodyParts.add(reminder.description!.trim());
    }
    return (title, bodyParts.isEmpty ? null : bodyParts.join('\n'));
  }

  Future<void> _scheduleRepeatAlertsIfNeeded(Reminder reminder) async {
    if (reminder.isCompleted) return;
    if (reminder.priority == ReminderPriority.normal) return;

    final baseId = _reminderBaseNotificationId(reminder.id);
    final payload = 'reminder|${reminder.id}';

    final delays = reminder.priority == ReminderPriority.urgent
        ? const [2, 4, 6, 8, 10, 15]
        : const [5, 10, 15];

    final (notifTitle, _) = _formatReminderNotification(reminder);
    for (var i = 0; i < delays.length; i++) {
      final scheduled = reminder.dateTime.add(Duration(minutes: delays[i]));
      if (scheduled.isBefore(DateTime.now())) continue;
      final id = _repeatIdStart + baseId + i;

      await _flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        notifTitle,
        '${reminder.description ?? ''}\n(Repeat alert)',
        tz.TZDateTime.from(scheduled, tz.local),
        _reminderNotificationDetails(),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );
    }
  }

  Future<void> scheduleAllReminderNotifications(
    List<Reminder> reminders, {
    bool forceReschedule = false,
  }) async {
    if (_notificationsScheduled && !forceReschedule) {
      debugPrint('Notifications already scheduled, skipping...');
      return;
    }

    await cancelReminderNotifications();

    await startForegroundService();

    for (final reminder in reminders) {
      if (!reminder.isCompleted && !reminder.isNotified) {
        await scheduleReminderNotification(reminder: reminder);
      }
    }
    _notificationsScheduled = true;
  }

  Future<void> cancelReminderNotificationChain({
    required String reminderId,
  }) async {
    final baseId = _reminderBaseNotificationId(reminderId);
    await _flutterLocalNotificationsPlugin.cancel(baseId);
    for (int i = 0; i < 6; i++) {
      await _flutterLocalNotificationsPlugin.cancel(
        _repeatIdStart + baseId + i,
      );
    }
    await cancelSnoozeNotification(baseId);
  }

  Future<void> scheduleHabitNotification({
    required int id,
    required String title,
    required TimeOfDay time,
    required RepeatOption repeat,
  }) async {
    if (!await hasPermission()) await requestPermission();

    final now = DateTime.now();
    var scheduledDate = DateTime(
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    final tzScheduledDate = tz.TZDateTime.from(scheduledDate, tz.local);

    try {
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        'Habit Reminder',
        'Time to complete: $title',
        tzScheduledDate,
        _habitNotificationDetails(),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: _getDateTimeComponents(repeat),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      String formattedTime =
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      debugPrint('Scheduled habit "$title" at $formattedTime (EXACT)');
    } catch (e) {
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        'Habit Reminder',
        'Time to complete: $title',
        tzScheduledDate,
        _habitNotificationDetails(),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: _getDateTimeComponents(repeat),
        androidScheduleMode: AndroidScheduleMode.inexact,
      );
      String formattedTime =
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      debugPrint(
        'Scheduled habit "$title" at $formattedTime (INEXACT - fallback)',
      );
    }
  }

  Future<void> scheduleAllHabitNotifications(
    List<Habit> habits, {
    bool forceReschedule = false,
  }) async {
    if (_notificationsScheduled && !forceReschedule) {
      return;
    }

    await cancelHabitNotifications();

    int idCounter = _habitIdStart;
    for (final habit in habits) {
      if (habit.isActive) {
        await scheduleHabitNotification(
          id: idCounter++,
          title: habit.title,
          time: habit.targetTime,
          repeat: RepeatOption.daily,
        );
      }
    }
  }

  DateTimeComponents _getDateTimeComponents(RepeatOption repeat) {
    switch (repeat) {
      case RepeatOption.daily:
        return DateTimeComponents.time;
      case RepeatOption.weekly:
        return DateTimeComponents.dayOfWeekAndTime;
      case RepeatOption.monthly:
        return DateTimeComponents.dayOfMonthAndTime;
    }
  }

  Future<void> showImmediateNotification({
    required String title,
    String? description,
    required String channel,
  }) async {
    if (!await hasPermission()) await requestPermission();

    await _flutterLocalNotificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      description,
      channel == 'habits'
          ? _habitNotificationDetails()
          : _reminderNotificationDetails(),
    );
  }

  Future<void> cancelNotification(int id) async {
    await _flutterLocalNotificationsPlugin.cancel(id);
  }

  Future<void> cancelHabitNotifications() async {
    for (int i = _habitIdStart; i < _habitIdStart + 1000; i++) {
      await _flutterLocalNotificationsPlugin.cancel(i);
    }
  }

  Future<void> cancelReminderNotifications() async {
    for (int i = _reminderIdStart; i < _reminderIdStart + 1000; i++) {
      await _flutterLocalNotificationsPlugin.cancel(i);
    }
  }

  Future<void> cancelAllNotifications() async {
    await _flutterLocalNotificationsPlugin.cancelAll();
  }

  Future<void> snoozeNotification({
    required String title,
    required String description,
    required int originalId,
    int snoozeMinutes = 10,
  }) async {
    final snoozeTime = DateTime.now().add(Duration(minutes: snoozeMinutes));
    final snoozeId = _snoozeIdStart + originalId;

    await _flutterLocalNotificationsPlugin.zonedSchedule(
      snoozeId,
      'Snoozed: $title',
      '$description\n(Snoozed for $snoozeMinutes minutes)',
      tz.TZDateTime.from(snoozeTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'reminders',
          'Reminders',
          channelDescription: 'Reminder notifications',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFF026873),
          category: AndroidNotificationCategory.reminder,
          actions: [
            AndroidNotificationAction('snooze_5', 'Snooze 5 min'),
            AndroidNotificationAction('snooze_15', 'Snooze 15 min'),
            AndroidNotificationAction('dismiss', 'Dismiss'),
          ],
        ),
        iOS: DarwinNotificationDetails(categoryIdentifier: 'REMINDER_CATEGORY'),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'snooze|$originalId',
    );
  }

  Future<void> scheduleSnoozeNotification({
    required String title,
    required String description,
    required int originalId,
    required DateTime snoozeUntil,
  }) async {
    final snoozeId = _snoozeIdStart + originalId;

    await _flutterLocalNotificationsPlugin.zonedSchedule(
      snoozeId,
      'Snoozed: $title',
      '$description\n(Snoozed until ${_formatTime(snoozeUntil)})',
      tz.TZDateTime.from(snoozeUntil, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'reminders',
          'Reminders',
          channelDescription: 'Reminder notifications',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFF026873),
          category: AndroidNotificationCategory.reminder,
          actions: [
            AndroidNotificationAction('snooze_5', 'Snooze 5 min'),
            AndroidNotificationAction('snooze_15', 'Snooze 15 min'),
            AndroidNotificationAction('dismiss', 'Dismiss'),
          ],
        ),
        iOS: DarwinNotificationDetails(categoryIdentifier: 'REMINDER_CATEGORY'),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'snooze|$originalId',
    );
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  Future<void> cancelSnoozeNotification(int originalId) async {
    final snoozeId = _snoozeIdStart + originalId;
    await _flutterLocalNotificationsPlugin.cancel(snoozeId);
  }

  Future<void> handleSnoozeAction(String action, int originalId) async {
    switch (action) {
      case 'snooze_5':
        await snoozeNotification(
          title: 'Reminder',
          description: 'Snoozed for 5 minutes',
          originalId: originalId,
          snoozeMinutes: 5,
        );
        break;
      case 'snooze_15':
        await snoozeNotification(
          title: 'Reminder',
          description: 'Snoozed for 15 minutes',
          originalId: originalId,
          snoozeMinutes: 15,
        );
        break;
      case 'dismiss':
        await cancelSnoozeNotification(originalId);
        break;
    }
  }

  Future<void> testNotification() async {
    await showImmediateNotification(
      title: 'Test Notification',
      description: 'This is a test notification!',
      channel: 'reminders',
    );
  }

  Future<void> forceRescheduleAllNotifications() async {
    _notificationsScheduled = false;
    debugPrint('Force rescheduling all notifications');
  }

  void dispose() {
    _notificationResponseController.close();
    _dataChangedController.close();
  }

  Future<void> startKeepAliveService() async {
    if (!Platform.isAndroid) return;
    try {
      await _serviceChannel.invokeMethod('startService');
      debugPrint('Keep-alive foreground service started');
    } catch (e) {
      debugPrint('Failed to start keep-alive service: $e');
    }
  }

  Future<void> stopKeepAliveService() async {
    if (!Platform.isAndroid) return;
    try {
      await _serviceChannel.invokeMethod('stopService');
      debugPrint('Keep-alive foreground service stopped');
    } catch (e) {
      debugPrint('Failed to stop keep-alive service: $e');
    }
  }
}

enum RepeatOption { daily, weekly, monthly }
