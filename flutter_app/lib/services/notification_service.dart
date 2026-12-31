import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'saturday_report_service.dart';

/// Schedules a recurring weekly local notification every Saturday.
class NotificationService {
  static const int saturdayNotificationId = 7001;
  static const String _channelId = 'saturday_report_channel';
  static const String _channelName = 'تقرير السبت الأسبوعي';
  static const String _channelDesc =
      'إشعار أسبوعي كل يوم سبت لعرض ملخص المصروفات حسب التصنيف';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final SaturdayReportService _reportService = const SaturdayReportService();
  bool _initialized = false;

  Future<void> initialize({
    void Function(String? payload)? onNotificationTap,
  }) async {
    if (_initialized || kIsWeb) return;
    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    try {
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          onNotificationTap?.call(response.payload);
        },
      );

      // Request Android 13+ notification permission when applicable.
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();

      _initialized = true;
    } catch (_) {
      // Safe no-op when running in widget tests or hosts without native notification bridge.
    }
  }

  Future<void> scheduleWeeklySaturdayReport({
    required bool enabled,
    required int hour,
    required int minute,
    String? summaryPreview,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) await initialize();
    if (!_initialized) return;

    try {
      await _plugin.cancel(id: saturdayNotificationId);
      if (!enabled) return;

      final nextSat = _reportService.nextSaturdayAt(
        DateTime.now(),
        hour: hour,
        minute: minute,
      );

      final scheduled = tz.TZDateTime.from(nextSat, tz.local);

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      await _plugin.zonedSchedule(
        id: saturdayNotificationId,
        title: 'تقرير السبت الأسبوعي جاهز 📊',
        body: summaryPreview ??
            'اطّلع الآن على ملخص مصروفاتك هذا الأسبوع (بقالة، بنزين، سكن، تطبيق).',
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: 'saturday_report',
      );
    } catch (_) {
      // Ignore scheduling failures on unsupported hosts/tests.
    }
  }

  Future<void> showInstantPreviewNotification({
    required double totalExpense,
    required int txCount,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) await initialize();
    if (!_initialized) return;

    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      );

      await _plugin.show(
        id: 7002,
        title: 'معاينة تقرير السبت 📊',
        body:
            'إجمالي مصروفات هذا الأسبوع: ${totalExpense.toStringAsFixed(2)} ر.س ($txCount عمليات).',
        notificationDetails: details,
        payload: 'saturday_report',
      );
    } catch (_) {
      // Ignore preview failures on unsupported hosts/tests.
    }
  }
}
