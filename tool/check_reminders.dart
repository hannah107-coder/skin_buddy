import 'dart:convert';
import 'dart:io';

import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;

import 'package:skin_buddy/care_reminders.dart';

void require(bool ok, String message) {
  if (!ok) throw StateError(message);
}

Map<String, void Function()> reminderChecks() {
  data.initializeTimeZones();
  final taipei = tz.getLocation('Asia/Taipei');
  const enabled = CareSettings(
    36,
    [CareReminder('a', '保濕', 480)],
    [CareReminder('b', '早餐', 480)],
    remindersEnabled: true,
  );
  return {
    '舊設定升級保留時間，且不會未經同意啟用通知': () {
      final old = CareSettings.defaults.toJson()..remove('remindersEnabled');
      final loaded = CareSettings.fromJson(jsonDecode(jsonEncode(old)));
      require(
        !loaded.remindersEnabled &&
            loaded.moisturizers.length == 3 &&
            loaded.meals.last.minutes == 1110,
        'legacy migration failed',
      );
    },
    '重啟後仍可讀回通知開關與中文名稱': () {
      final loaded = CareSettings.fromJson(
        jsonDecode(jsonEncode(enabled.toJson())),
      );
      require(
        loaded.remindersEnabled && loaded.meals.single.name == '早餐',
        'roundtrip failed',
      );
    },
    '關閉提醒時不建立排程': () {
      require(
        makeReminderPlan(CareSettings.defaults).isEmpty,
        'off still schedules',
      );
    },
    '同時間不同提醒保留各自排程，且重新產生不會增加數量': () {
      final first = makeReminderPlan(enabled);
      final second = makeReminderPlan(enabled);
      require(
        first.length == 2 && first.map((x) => x.id).toSet().length == 2,
        'collision',
      );
      require(
        first.map((x) => x.id).join(',') == second.map((x) => x.id).join(','),
        'ids changed',
      );
    },
    '編輯與刪除產生新排程，原始設定保持不變': () {
      const edited = CareSettings(
        36,
        [CareReminder('a', '保濕', 540)],
        [],
        remindersEnabled: true,
      );
      final plan = makeReminderPlan(edited);
      require(
        plan.length == 1 && plan.single.minutes == 540,
        'edit not reflected',
      );
      require(
        makeReminderPlan(enabled).length == 2 &&
            enabled.moisturizers.single.minutes == 480,
        'mutated',
      );
    },
    '今天尚未到的時間安排在今天': () {
      final next = nextReminderTime(
        tz.TZDateTime(taipei, 2026, 10, 29, 7),
        480,
      );
      require(next.day == 29 && next.hour == 8, 'wrong same-day schedule');
    },
    '到點或已過的時間安排在明天，跨年仍正確': () {
      final next = nextReminderTime(
        tz.TZDateTime(taipei, 2026, 12, 31, 8),
        480,
      );
      require(
        next.year == 2027 && next.month == 1 && next.day == 1 && next.hour == 8,
        'wrong next day',
      );
    },
    '日光節約時間切換後仍維持當地九點': () {
      final ny = tz.getLocation('America/New_York');
      final now = tz.TZDateTime(ny, 2026, 3, 7, 10);
      final next = nextReminderTime(now, 540);
      require(
        next.day == 8 && next.hour == 9 && next.timeZoneOffset.inHours == -4,
        'DST drift',
      );
    },
    '無效提醒時間不會進入排程': () {
      var rejected = false;
      try {
        nextReminderTime(tz.TZDateTime(taipei, 2026), 1440);
      } on RangeError {
        rejected = true;
      }
      require(rejected, 'invalid time accepted');
    },
  };
}

void main() {
  final checks = reminderChecks();
  for (final check in checks.entries) {
    check.value();
  }
  stdout.writeln('${checks.length} reminder checks passed');
}
