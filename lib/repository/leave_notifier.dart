import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:timezone/timezone.dart' as tz;

/// What the user did with a "time to leave" notification.
enum LeaveAction { open, snooze, turnOff }

/// Shows the "time to leave" notifications (US 9.4).
abstract class LeaveNotifier {
  /// [onAction] gets the alert's id, also when the notification was what
  /// started the app.
  Future<void> start(void Function(LeaveAction, int alertId) onAction);
  Future<bool> askPermission();

  /// Shows it at [at]; [weekly] repeats it on that weekday.
  Future<void> schedule(int id, int alertId, DateTime at,
      {required String title, required String body, required bool weekly});
  Future<void> cancel(int id);
}

class PhoneLeaveNotifier implements LeaveNotifier {
  final _plugin = FlutterLocalNotificationsPlugin();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<void> start(
      void Function(LeaveAction, int alertId) onAction) async {
    void handle(NotificationResponse? r) {
      final id = int.tryParse(r?.payload ?? '');
      if (r == null || id == null) return;
      onAction(
          switch (r.actionId) {
            'snooze' => LeaveAction.snooze,
            'off' => LeaveAction.turnOff,
            _ => LeaveAction.open,
          },
          id);
    }

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false),
      ),
      onDidReceiveNotificationResponse: handle,
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      handle(launch!.notificationResponse);
    }
  }

  @override
  Future<bool> askPermission() async {
    final android = _android;
    if (android != null) {
      final allowed = await android.requestNotificationsPermission() ?? true;
      // Opens the phone's "alarms" setting once; without it Android may show
      // the alert some minutes late.
      if (allowed && !(await android.canScheduleExactNotifications() ?? true)) {
        await android.requestExactAlarmsPermission();
      }
      return allowed;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, sound: true) ??
        true;
  }

  @override
  Future<void> schedule(int id, int alertId, DateTime at,
      {required String title,
      required String body,
      required bool weekly}) async {
    // On the minute where the phone allows it, else a few minutes around it.
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    await _plugin.zonedSchedule(
      id: id,
      // Nepal has no summer time, so the same UTC time each week is right.
      scheduledDate: tz.TZDateTime.from(at, tz.UTC),
      title: title,
      body: body,
      payload: '$alertId',
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents:
          weekly ? DateTimeComponents.dayOfWeekAndTime : null,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'leave_now',
          trNow('Time to leave'),
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          actions: [
            AndroidNotificationAction('snooze', trNow('Snooze 5 min'),
                showsUserInterface: true),
            AndroidNotificationAction('off', trNow('Turn off'),
                showsUserInterface: true),
          ],
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  @override
  Future<void> cancel(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('Could not cancel notification $id: $e');
    }
  }
}
