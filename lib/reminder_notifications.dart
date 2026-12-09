import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'care_reminders.dart';

class CareNotificationStatus {
  const CareNotificationStatus({
    required this.allowed,
    required this.exact,
    required this.pending,
    required this.timezone,
  });
  final bool allowed;
  final bool exact;
  final int pending;
  final String timezone;
}

class CareNotifications {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  Future<void>? _initialization;
  Future<void> _tail = Future<void>.value();

  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  AndroidFlutterLocalNotificationsPlugin get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()!;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'skin_buddy_care_v1',
      '保濕與飲食提醒',
      channelDescription: '依照提醒設定發送的保濕與用餐紀錄提醒',
      importance: Importance.high,
      priority: Priority.high,
      visibility: NotificationVisibility.private,
      icon: 'ic_stat_skin_buddy',
    ),
  );

  Future<void> _initialize() async {
    if (!supported) throw UnsupportedError('請在 Android 手機或模擬器中測試通知。');
    if (_initialization != null) return _initialization;
    _initialization = () async {
      tz_data.initializeTimeZones();
      final zone = await FlutterTimezone.getLocalTimezone();
      final timezoneId = switch (zone.identifier) {
        'GMT' => 'Etc/GMT',
        'UTC' => 'Etc/UTC',
        _ => zone.identifier,
      };
      tz.setLocalLocation(tz.getLocation(timezoneId));
      final result = await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_skin_buddy'),
        ),
      );
      if (result != true) throw StateError('通知初始化失敗，請重新開啟 App。');
    }();
    try {
      await _initialization;
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  Future<bool> requestPermission() async {
    await _initialize();
    await _android.requestNotificationsPermission();
    return await _android.areNotificationsEnabled() ?? false;
  }

  Future<void> openSystemSettings() async {
    await _initialize();
    await _android.openAppNotificationSettings();
  }

  Future<void> requestExactPermission() async {
    await _initialize();
    await _android.requestExactAlarmsPermission();
  }

  Future<CareNotificationStatus> status() async {
    await _initialize();
    final pending = await _plugin.pendingNotificationRequests();
    return CareNotificationStatus(
      allowed: await _android.areNotificationsEnabled() ?? false,
      exact: await _android.canScheduleExactNotifications() ?? false,
      pending: pending
          .where((item) => item.id >= 20000 && item.id < 20100)
          .length,
      timezone: tz.local.name,
    );
  }

  Future<void> showTest() async {
    await _initialize();
    if (!(await _android.areNotificationsEnabled() ?? false)) {
      throw StateError('請先允許顯示通知。');
    }
    await _plugin.show(
      id: 19000,
      title: '膚溫日誌・測試通知',
      body: '你已收到真正的 Android 通知。',
      notificationDetails: _details,
      payload: 'skin_buddy:test',
    );
  }

  Future<void> showTemperatureChange(
    double value,
    double reference, {
    String? patient,
  }) async {
    if (!supported) return;
    await _initialize();
    if (!(await _android.areNotificationsEnabled() ?? false)) return;
    await _plugin.show(
      id: 19001,
      title: patient == null ? '追蹤部位的溫度較平常高' : '$patient｜請查看追蹤部位',
      body:
          '目前 ${value.toStringAsFixed(1)} °C，這次量測基準 ${reference.toStringAsFixed(1)} °C。請查看皮膚與裝置貼合情況。',
      notificationDetails: _details,
    );
  }

  // Serial operations prevent a slower update from overwriting a later edit.
  Future<void> clearForProfileSwitch() {
    final next = _tail.then((_) async {
      if (!supported) return;
      await _initialize();
      await _plugin.cancelAll();
    });
    _tail = next.catchError((Object _) {});
    return next;
  }

  Future<void> apply(CareSettings settings) =>
      _schedule(() => makeReminderPlan(settings));

  Future<void> applyFamily(
    Future<List<({String name, CareSettings settings})>> Function() load,
  ) => _schedule(() async => makeFamilyReminderPlan(await load()));

  Future<void> _schedule(FutureOr<List<DailyReminderPlan>> Function() load) {
    final next = _tail.then((_) async {
      if (supported) await _apply(await load());
    });
    _tail = next.catchError((Object _) {});
    return next;
  }

  Future<void> _cancelDaily() async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final item in pending) {
      if (item.id >= 20000 && item.id < 20100) {
        await _plugin.cancel(id: item.id);
      }
    }
  }

  Future<void> _apply(List<DailyReminderPlan> plan) async {
    if (!supported) return;
    await _initialize();
    // Re-read the device timezone when rescheduling, including after travel.
    final zone = await FlutterTimezone.getLocalTimezone();
    final timezoneId = switch (zone.identifier) {
      'GMT' => 'Etc/GMT',
      'UTC' => 'Etc/UTC',
      _ => zone.identifier,
    };
    tz.setLocalLocation(tz.getLocation(timezoneId));
    await _cancelDaily();
    if (plan.isEmpty) return;
    if (!(await _android.areNotificationsEnabled() ?? false)) {
      throw StateError('時間已儲存，但系統未允許顯示通知。');
    }
    final exact = await _android.canScheduleExactNotifications() ?? false;
    final now = tz.TZDateTime.now(tz.local);
    try {
      for (final item in plan) {
        await _plugin.zonedSchedule(
          id: item.id,
          title: item.title,
          body: item.body,
          scheduledDate: nextReminderTime(now, item.minutes),
          notificationDetails: _details,
          androidScheduleMode: exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: 'skin_buddy:daily:${item.id}',
        );
      }
    } catch (_) {
      await _cancelDaily();
      rethrow;
    }
  }
}
