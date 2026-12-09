import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skin_buddy/care_log.dart';
import 'package:skin_buddy/care_reminders.dart';
import 'package:skin_buddy/main.dart';
import 'package:skin_buddy/temperature_watch.dart';

class _OldStore implements RecordStore {
  @override
  Future<List<SkinRecord>> load() async => [];
  @override
  Future<void> save(List<SkinRecord> records) async {}
}

void main() {
  test('不將 BLE 感測器錯誤或超範圍資料當成溫度', () {
    expect(parseBleTemperature('{"t":33.4}'), 33.4);
    for (final packet in [
      '{"e":"sensor"}',
      '{"t":99}',
      '{"t":"32"}',
      'not-json',
    ]) {
      expect(parseBleTemperature(packet), isNull);
    }
  });

  test('不因單筆升溫通知，持續升溫僅通知一次，缺測需重建基準', () {
    final detector = TemperatureWatch(maxGap: const Duration(seconds: 12));
    final start = DateTime(2026, 11, 19);
    bool sample(int sec, double temp) =>
        detector.add(start.add(Duration(seconds: sec)), temp);
    for (var sec = 0; sec <= 180; sec += 10) {
      expect(sample(sec, 32), false);
    }
    expect(detector.reference, 32);
    expect(sample(190, 33), false);
    expect(sample(200, 32), false);
    for (final sec in [210, 220, 230]) {
      expect(sample(sec, 33), false);
    }
    expect(sample(240, 33), true);
    expect(sample(250, 33), false);
    expect(sample(300, 35), false);
    expect(detector.reference, isNull);
  });

  test('舊提醒設定能升級，修改三餐不移除新增的拍照與用藥', () {
    final old = CareSettings.fromJson({
      'threshold': 36,
      'moisturizers': [],
      'meals': [],
      'remindersEnabled': true,
    });
    expect(old.photoReminder, isNull);
    final settings = old
        .copyWith(
          photoReminder: const CareReminder('p', '拍照', 1200),
          medications: const [CareReminder('med', '晚間擦藥', 1260)],
        )
        .copyWith(meals: const [CareReminder('dinner', '晚餐', 1110)]);
    final plan = makeReminderPlan(CareSettings.fromJson(settings.toJson()));
    expect(plan.map((x) => x.minutes), [1110, 1260, 1200]);
    expect(plan.map((x) => x.id).toSet(), hasLength(3));
    expect(
      makeReminderPlan(settings.copyWith(remindersEnabled: false)),
      isEmpty,
    );
  });

  test('照片只與最近的同部位紀錄比較，未判斷不會顯示成相同', () {
    SkinObservation record(String id, int day, String site, [String? prev]) =>
        SkinObservation(
          id: id,
          time: DateTime(2026, 11, day),
          site: site,
          photo: 'photo.jpg',
          previousId: prev,
          answers: const ['1', '?', '0', '-1'],
          scratch: '無法確認',
        );
    final first = record('a', 1, '左手肘');
    final other = record('b', 2, '右手肘');
    final current = record('c', 3, '左手肘', 'a');
    expect(
      previousObservation([first, other, current], '左手肘', current.time),
      first,
    );
    final saved = SkinObservation.fromJson(current.toJson());
    expect(saved.summary, contains('腫起或凸點：無法判斷'));
    expect(saved.itch, isNull);
  });

  test('餐點升級保留舊紀錄，飲料及自訂明細可以往返讀寫', () {
    final old = FoodRecord.fromJson({
      'id': 'a',
      'time': '2026-11-19T18:00:00',
      'meal': '晚餐',
      'food': '炒飯',
      'provider': '家中',
      'reaction': '',
    });
    expect(old.items, isEmpty);
    expect(old.photo, isNull);
    final updated = FoodRecord(
      id: 'b',
      time: old.time,
      meal: '飲料',
      food: '牛奶',
      provider: '家中',
      reaction: '',
      items: const ['牛奶'],
      photo: '/private/photo.jpg',
    );
    final result = FoodRecord.fromJson(updated.toJson());
    expect(result.items, ['牛奶']);
    expect(result.photo, '/private/photo.jpg');
  });

  testWidgets('測溫預設關閉，仍顯示所有照護入口', (tester) async {
    SharedPreferences.setMockInitialValues({});
    // No Firebase source or BLE service is supplied.
    await tester.pumpWidget(MyApp(store: _OldStore(), caregiverMode: true));
    await tester.pumpAndSettle();
    expect(find.text('拍照與皮膚問答'), findsOneWidget);
    expect(find.text('照護日曆'), findsOneWidget);
    expect(find.text('今日照護勾選'), findsOneWidget);
    expect(find.byKey(const Key('firebaseTemperature')), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
