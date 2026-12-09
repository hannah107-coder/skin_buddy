import 'firebase_sensor.dart';

class TemperatureRecord {
  const TemperatureRecord({
    required this.time,
    required this.celsius,
    this.source = 'manual',
    this.site,
  });
  final DateTime time;
  final double celsius;
  final String source;
  final String? site;
  bool get isFirebase => source == 'firebase';
  String get sourceLabel => switch (source) {
    'firebase' => 'Firebase',
    'ble' => site == null ? 'BLE 裝置' : 'BLE｜$site',
    _ => '手動輸入（舊紀錄）',
  };

  Map<String, Object> toJson() => {
    'time': time.toIso8601String(),
    'celsius': celsius,
    'source': source,
    'site': ?site,
  };

  factory TemperatureRecord.fromJson(Map<String, dynamic> json) {
    final value = (json['celsius'] as num).toDouble();
    final source = json['source'] as String? ?? 'manual';
    if (!value.isFinite ||
        value < 0 ||
        value > 100 ||
        !['manual', 'firebase', 'ble'].contains(source)) {
      throw const FormatException('溫度紀錄格式不正確。');
    }
    return TemperatureRecord(
      time: DateTime.parse(json['time'] as String).toLocal(),
      celsius: value,
      source: source,
      site: json['site'] as String?,
    );
  }
}

/// One genuine timestamped Firebase sample per minute, up to 30 days.
/// Legacy manual records are preserved and are never shown as live data.
List<TemperatureRecord> collectFirebaseReading(
  List<TemperatureRecord> records,
  FirebaseSensorReading reading,
  DateTime now,
) {
  final time = reading.updatedAt;
  if (time == null || reading.isStale(now, const Duration(minutes: 2))) {
    return records;
  }
  final minute = time.millisecondsSinceEpoch ~/ 60000;
  if (records.any(
    (record) =>
        record.isFirebase &&
        record.time.millisecondsSinceEpoch ~/ 60000 == minute,
  )) {
    return records;
  }
  final cutoff = now.subtract(const Duration(days: 30));
  return [
    TemperatureRecord(
      time: time,
      celsius: reading.temperature,
      source: 'firebase',
    ),
    ...records.where(
      (record) => !record.isFirebase || !record.time.isBefore(cutoff),
    ),
  ]..sort((a, b) => b.time.compareTo(a.time));
}
