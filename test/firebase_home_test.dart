import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skin_buddy/firebase_sensor.dart';
import 'package:skin_buddy/main.dart';

class HomeRecordStore implements RecordStore {
  @override
  Future<List<SkinRecord>> load() async => [];
  @override
  Future<void> save(List<SkinRecord> records) async {}
}

void main() {
  testWidgets('今日只提供 Firebase，舊手動紀錄不會當成最新感測值', (tester) async {
    final temperatures = MemoryTemperatureStore()
      ..records = [TemperatureRecord(time: DateTime.now(), celsius: 99)];
    await tester.pumpWidget(
      MyApp(store: HomeRecordStore(), temperatureStore: temperatures),
    );
    await tester.pumpAndSettle();
    expect(find.text('感測器資料來源'), findsNothing);
    expect(find.text('手動記錄溫度'), findsNothing);
    expect(find.text('Firebase'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('firebaseTemperature'))).data,
      '-- °C',
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Firebase 新資料顯示並保存為 Firebase 圖表紀錄', (tester) async {
    final now = DateTime.now();
    final temperatures = MemoryTemperatureStore();
    final source = FirebaseSensorSource(
      databaseUrl: 'https://test.firebaseio.com',
      now: () => now,
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'temperature': 36.4,
            'updatedAt': now.millisecondsSinceEpoch,
          }),
          200,
        ),
      ),
    );
    await tester.pumpWidget(
      MyApp(
        store: HomeRecordStore(),
        temperatureStore: temperatures,
        firebaseSensor: source,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('firebaseTemperature'))).data,
      '36.4 °C',
    );
    expect(temperatures.records, hasLength(1));
    expect(temperatures.records.single.isFirebase, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('沒有更新時間可顯示讀值，但不假造圖表紀錄', (tester) async {
    final temperatures = MemoryTemperatureStore();
    final source = FirebaseSensorSource(
      databaseUrl: 'https://test.firebaseio.com',
      client: MockClient(
        (_) async => http.Response('{"temperature":35.5}', 200),
      ),
    );
    await tester.pumpWidget(
      MyApp(
        store: HomeRecordStore(),
        temperatureStore: temperatures,
        firebaseSensor: source,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('firebaseTemperature'))).data,
      '35.5 °C',
    );
    expect(find.textContaining('無法確認量測時間'), findsOneWidget);
    expect(temperatures.records, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
