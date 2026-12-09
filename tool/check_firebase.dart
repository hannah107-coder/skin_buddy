import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skin_buddy/firebase_sensor.dart';
import 'package:skin_buddy/temperature_record.dart';

void require(bool condition, String description) {
  if (!condition) throw StateError(description);
}

Future<void> rejects(FutureOr<void> Function() action, String message) async {
  try {
    await action();
  } on FirebaseSensorException catch (error) {
    require(error.message.contains(message), 'Wrong error: ${error.message}');
    return;
  }
  throw StateError('Expected FirebaseSensorException');
}

Map<String, Future<void> Function()> firebaseChecks() {
  final now = DateTime.utc(2026, 11, 16, 12, 30, 15);
  const root =
      'https://example-default-rtdb.asia-southeast1.firebasedatabase.app';
  FirebaseSensorReading reading({DateTime? time, double value = 36.4}) =>
      FirebaseSensorReading(
        temperature: value,
        receivedAt: now,
        updatedAt: time ?? now,
      );
  return {
    '資料庫根網址只會讀取 current_sensor.json': () async {
      require(
        firebaseSensorEndpoint(root).toString() == '$root/current_sensor.json',
        'Wrong node',
      );
      require(
        firebaseSensorEndpoint('$root/current_sensor.json').toString() ==
            '$root/current_sensor.json',
        'Appended duplicate node',
      );
    },
    '拒絕非 HTTPS、非 Firebase 或帶有憑證的網址': () async {
      for (final bad in [
        'http://example.firebaseio.com',
        'https://example.com',
        '$root/?auth=secret',
        '$root/other_data',
      ]) {
        await rejects(() {
          firebaseSensorEndpoint(bad);
        }, bad.endsWith('other_data') ? '根網址' : 'HTTPS');
      }
    },
    '整數與字串溫度可讀取，但不會假造量測時間': () async {
      final a = FirebaseSensorReading.fromJson({'temperature': 36}, now);
      final b = FirebaseSensorReading.fromJson({'temperature': '36.4'}, now);
      require(a.temperature == 36 && b.temperature == 36.4, 'Wrong value');
      require(
        a.updatedAt == null && a.receivedAt == now,
        'Fabricated sensor timestamp',
      );
    },
    '沒有資料時顯示明確錯誤': () => rejects(() {
      FirebaseSensorReading.fromJson(null, now);
    }, '尚無資料'),
    '錯誤溫度會被拒絕': () async {
      for (final bad in [-1, 101, 'NaN', 'Infinity', true, null]) {
        await rejects(() {
          FirebaseSensorReading.fromJson({'temperature': bad}, now);
        }, '溫度');
      }
    },
    '秒數時間戳不會被誤認為毫秒': () => rejects(() {
      FirebaseSensorReading.fromJson({
        'temperature': 36,
        'updatedAt': 1794832215,
      }, now);
    }, '毫秒'),
    '未來時間不會被當成新資料': () => rejects(() {
      FirebaseSensorReading.fromJson({
        'temperature': 36,
        'updatedAt': now.add(const Duration(minutes: 3)).millisecondsSinceEpoch,
      }, now);
    }, '超前'),
    '舊資料會標示為過期': () async {
      require(
        reading(time: now.subtract(const Duration(minutes: 3)))
            .isStale(now, const Duration(minutes: 2)),
        'Stale reading accepted as current',
      );
    },
    'HTTP 讀取使用 GET 且解析實際回應': () async {
      final source = FirebaseSensorSource(
        databaseUrl: root,
        now: () => now,
        client: MockClient((request) async {
          require(
            request.method == 'GET' &&
                request.url.path == '/current_sensor.json',
            'Unexpected write or path',
          );
          return http.Response(
            jsonEncode({
              'temperature': 35.8,
              'updatedAt': now.millisecondsSinceEpoch,
            }),
            200,
          );
        }),
      );
      try {
        final value = await source.fetch();
        require(
          value.temperature == 35.8 && value.updatedAt!.isAtSameMomentAs(now),
          'Response mismatch',
        );
      } finally {
        source.close();
      }
    },
    '未設定網址時不發出網路請求': () async {
      var called = false;
      final source = FirebaseSensorSource(
        databaseUrl: '',
        client: MockClient((_) async {
          called = true;
          return http.Response('{}', 200);
        }),
      );
      try {
        await rejects(source.fetch, '尚未設定');
        require(!called, 'Sent request without configuration');
      } finally {
        source.close();
      }
    },
    '讀取被拒絕時不會回傳假的溫度': () async {
      for (final status in [401, 403]) {
        final source = FirebaseSensorSource(
          databaseUrl: root,
          client: MockClient(
            (_) async => http.Response('{"error":"Permission denied"}', status),
          ),
        );
        try {
          await rejects(source.fetch, '拒絕讀取');
        } finally {
          source.close();
        }
      }
    },
    '伺服器錯誤會保留 HTTP 狀態供排查': () async {
      final source = FirebaseSensorSource(
        databaseUrl: root,
        client: MockClient((_) async => http.Response('unavailable', 503)),
      );
      try {
        await rejects(source.fetch, '503');
      } finally {
        source.close();
      }
    },
    '無效 JSON 回應不會進入歷史紀錄': () async {
      final source = FirebaseSensorSource(
        databaseUrl: root,
        client: MockClient((_) async => http.Response('invalid json', 200)),
      );
      try {
        await rejects(source.fetch, '解析');
      } finally {
        source.close();
      }
    },
    '逾時會結束等待並允許重試': () async {
      final source = FirebaseSensorSource(
        databaseUrl: root,
        timeout: const Duration(milliseconds: 2),
        client: MockClient((_) => Completer<http.Response>().future),
      );
      try {
        await rejects(source.fetch, '逾時');
      } finally {
        source.close();
      }
    },
    '同一筆或同分鐘的重複讀取不會增加紀錄': () async {
      final first = collectFirebaseReading([], reading(), now);
      final second = collectFirebaseReading(first, reading(value: 36.7), now);
      require(
        first.length == 1 && identical(first, second),
        'Duplicate reading',
      );
      final nextTime = now.add(const Duration(minutes: 1));
      final third = collectFirebaseReading(
        second,
        reading(time: nextTime),
        nextTime,
      );
      require(
        third.length == 2 && third.first.isFirebase,
        'Next minute missing',
      );
    },
    '無量測時間或過期資料不會寫入圖表': () async {
      final original = <TemperatureRecord>[];
      require(
        identical(
          collectFirebaseReading(
            original,
            FirebaseSensorReading(temperature: 36, receivedAt: now),
            now,
          ),
          original,
        ),
        'Unknown-time reading saved',
      );
      require(
        identical(
          collectFirebaseReading(
            original,
            reading(time: now.subtract(const Duration(minutes: 3))),
            now,
          ),
          original,
        ),
        'Stale reading saved',
      );
    },
    '保留舊手動紀錄，僅修剪超過 30 天的 Firebase 紀錄': () async {
      final old = now.subtract(const Duration(days: 40));
      final manual = TemperatureRecord(time: old, celsius: 34);
      final result = collectFirebaseReading(
        [manual, TemperatureRecord(time: old, celsius: 35, source: 'firebase')],
        reading(),
        now,
      );
      require(
        result.length == 2 && result.contains(manual),
        'Legacy data lost',
      );
    },
    '舊版紀錄讀回後仍標為舊資料，新資料保留 Firebase 來源': () async {
      final old = TemperatureRecord.fromJson({
        'time': now.toIso8601String(),
        'celsius': 36,
      });
      final fresh = TemperatureRecord.fromJson(
        TemperatureRecord(time: now, celsius: 36, source: 'firebase').toJson(),
      );
      require(
        !old.isFirebase && old.sourceLabel.contains('舊紀錄') && fresh.isFirebase,
        'Source migration failed',
      );
    },
  };
}

Future<void> main() async {
  final checks = firebaseChecks();
  for (final entry in checks.entries) {
    await entry.value();
  }
  stdout.writeln('${checks.length} Firebase checks passed');
}
