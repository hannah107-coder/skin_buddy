import 'dart:convert';
import 'dart:math';

abstract final class CareKeys {
  static const records = 'skin_buddy.prototype.records.v1';
  static const temperatures = 'skin_buddy.prototype.temperatures.v1';
  static const flares = 'skin_buddy.prototype.flares.v1';
  static const food = 'skin_buddy.prototype.food.v1';
  static const settings = 'skin_buddy.prototype.care_settings.v1';
  static const log = 'skin_buddy.caregiver_log.v1';
  static const cloud = {records, temperatures, flares, food, settings, log};
  static const patients = 'skin_buddy.patients.v1';
  static const selected = 'skin_buddy.last_patient.v1';
  static final _scope = RegExp(r'^patient/([a-z0-9]{1,32})/(.+)$');

  static String forPatient(String id, String key) => 'patient/$id/$key';
  static String? patientOf(String key) => _scope.firstMatch(key)?.group(1);
  static String unscoped(String key) => _scope.firstMatch(key)?.group(2) ?? key;
  static bool isCloud(String key) =>
      key == patients || cloud.contains(unscoped(key));
}

class PatientProfile {
  const PatientProfile(this.id, this.name);
  final String id, name;
  static const first = PatientProfile('patient1', '患者 1');
  static const maxCount = 12;
  static final _id = RegExp(r'^[a-z0-9]{1,32}$');

  static String? nameError(String name, Iterable<PatientProfile> others) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '請輸入患者名稱。';
    if (trimmed.runes.length > 24) return '患者名稱最多 24 個字。';
    if (RegExp(r'[\x00-\x1f\x7f]').hasMatch(trimmed)) return '名稱請使用單行文字。';
    if (others.any(
      (item) => item.name.toLowerCase() == trimmed.toLowerCase(),
    )) {
      return '已經有相同的名稱。';
    }
    return null;
  }

  static List<PatientProfile> read(String? raw) {
    if (raw == null) return [first];
    final parsed = jsonDecode(raw) as List;
    final profiles = <PatientProfile>[];
    if (parsed.isEmpty || parsed.length > maxCount) {
      throw const FormatException('Invalid patient list size');
    }
    for (final item in parsed) {
      final id = item['id'] as String, name = item['name'] as String;
      if (!_id.hasMatch(id) ||
          profiles.any((patient) => patient.id == id) ||
          nameError(name, profiles) != null) {
        throw const FormatException('Invalid patient');
      }
      profiles.add(PatientProfile(id, name));
    }
    if (profiles.every((patient) => patient.id != first.id)) {
      throw const FormatException('Default patient missing');
    }
    return profiles;
  }

  static String encode(Iterable<PatientProfile> profiles) => jsonEncode([
    for (final p in profiles) {'id': p.id, 'name': p.name},
  ]);

  static String newId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  static String nextName(List<PatientProfile> profiles) {
    for (var i = 1; ; i++) {
      final candidate = '患者 $i';
      if (nameError(candidate, profiles) == null) return candidate;
    }
  }
}

/// Move the old single-patient keys as a unit. An untouched account stays empty.
Map<String, String> migrateFamily(Map<String, String> values) {
  if (!CareKeys.cloud.any(values.containsKey)) return values;
  if (values.containsKey(CareKeys.patients) ||
      values.keys.any(
        (key) => CareKeys.isCloud(key) && CareKeys.patientOf(key) != null,
      )) {
    throw const FormatException('Mixed single-patient and family data');
  }
  return {
    CareKeys.patients: PatientProfile.encode([PatientProfile.first]),
    for (final entry in values.entries)
      if (CareKeys.cloud.contains(entry.key))
        CareKeys.forPatient(PatientProfile.first.id, entry.key): entry.value
      else
        entry.key: entry.value,
  };
}

void validateFamilyPayload(Map<String, String> values) {
  final raw = values[CareKeys.patients];
  final patients = PatientProfile.read(raw).map((item) => item.id).toSet();
  for (final key in values.keys) {
    if (key == CareKeys.patients) continue;
    final id = CareKeys.patientOf(key);
    if (!CareKeys.isCloud(key) ||
        (raw == null && id != null) ||
        (raw != null && !patients.contains(id))) {
      throw const FormatException('Invalid patient record key');
    }
  }
}
