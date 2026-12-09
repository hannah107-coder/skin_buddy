import 'dart:convert';

import 'care_platform_stub.dart'
    if (dart.library.ui) 'care_platform_flutter.dart';
import 'care_storage.dart';
import 'family_records.dart';
export 'family_records.dart';

typedef CareState = ({
  Map<String, String> values,
  String? tag,
  int revision,
  int synced,
});

class CarePreferences {
  CarePreferences({this.uid, CareLocalStorage? storage})
    : _storage = storage ?? openCareStorage();

  final String? uid;
  String? get photoOwner => uid;
  final CareLocalStorage _storage;
  Future<void> _tail = Future.value();
  void Function()? onSaved;
  String get _accountKey => 'skin_buddy.account.v1.$uid';

  Future<T> _queue<T>(Future<T> Function() fn) {
    final next = _tail.then((_) => fn());
    _tail = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<CareState> _read() async {
    final raw = await _storage.getString(_accountKey);
    if (raw == null) {
      return (values: <String, String>{}, tag: null, revision: 0, synced: 0);
    }
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return (
      values: (data['values'] as Map).cast<String, String>(),
      tag: data['tag'] as String?,
      revision: data['revision'] as int,
      synced: data['synced'] as int,
    );
  }

  Future<void> _write(CareState state) => _storage.setString(
    _accountKey,
    jsonEncode({
      'values': state.values,
      'tag': state.tag,
      'revision': state.revision,
      'synced': state.synced,
    }),
  );

  Future<String?> getString(String key) => uid == null
      ? _storage.getString(key)
      : _queue(() async => (await _read()).values[key]);

  Future<void> setString(String key, String value) async {
    if (uid == null) return _storage.setString(key, value);
    final cloudKey = CareKeys.isCloud(key);
    final scoped = CareKeys.patientOf(key);
    final changed = await _queue(() async {
      final old = await _read();
      if (old.values[key] == value) return false;
      final current = cloudKey && scoped != null
          ? migrateFamily(old.values)
          : old.values;
      final family = current[CareKeys.patients];
      if (cloudKey &&
          scoped != null &&
          !PatientProfile.read(family).any((p) => p.id == scoped)) {
        throw const FormatException('Unknown patient');
      }
      await _write((
        values: {
          ...current,
          if (cloudKey && scoped != null && family == null)
            CareKeys.patients: PatientProfile.encode([PatientProfile.first]),
          key: value,
        },
        tag: old.tag,
        revision: old.revision + (cloudKey ? 1 : 0),
        synced: old.synced,
      ));
      return true;
    });
    if (changed && cloudKey) onSaved?.call();
  }

  Future<void> prepareFamily() async {
    final changed = await _queue(() async {
      final current = await _read();
      final next = migrateFamily(current.values);
      if (identical(current.values, next)) return false;
      await _write((
        values: next,
        tag: current.tag,
        revision: current.revision + 1,
        synced: current.synced,
      ));
      return true;
    });
    if (changed) onSaved?.call();
  }

  Future<List<PatientProfile>> patients() async =>
      PatientProfile.read(await getString(CareKeys.patients));

  Future<PatientProfile> savePatient(String name, {String? id}) async {
    final patient = await _queue(() async {
      final old = await _read();
      final values = migrateFamily(old.values);
      final profiles = PatientProfile.read(values[CareKeys.patients]);
      final at = id == null ? -1 : profiles.indexWhere((p) => p.id == id);
      if ((id != null && at == -1) ||
          (id == null && profiles.length >= PatientProfile.maxCount)) {
        throw StateError('Invalid patient update');
      }
      final error = PatientProfile.nameError(
        name,
        profiles.where((p) => p.id != id),
      );
      if (error != null) throw FormatException(error);
      final patient = PatientProfile(id ?? PatientProfile.newId(), name.trim());
      if (at < 0) {
        profiles.add(patient);
      } else {
        profiles[at] = patient;
      }
      await _write((
        values: {...values, CareKeys.patients: PatientProfile.encode(profiles)},
        tag: old.tag,
        revision: old.revision + 1,
        synced: old.synced,
      ));
      return patient;
    });
    onSaved?.call();
    return patient;
  }

  Future<Map<String, String>> guestRecords() async {
    assert(uid == null);
    final result = <String, String>{};
    for (final key in CareKeys.cloud) {
      final value = await _storage.getString(key);
      if (value != null) result[key] = value;
    }
    return result;
  }

  Future<CareState> snapshot() => _queue(_read);

  Future<void> acknowledge(String tag, int sentRevision) => _queue(() async {
    final old = await _read();
    await _write((
      values: old.values,
      tag: tag,
      revision: old.revision,
      synced: sentRevision,
    ));
  });

  Future<bool> replaceCloudValues(
    CareState expected,
    Map<String, String> values,
    String tag, {
    bool pendingUpload = false,
  }) => _queue(() async {
    final old = await _read();
    if (old.revision != expected.revision || old.tag != expected.tag) {
      return false;
    }
    await _write((
      values: {
        for (final item in old.values.entries)
          if (!CareKeys.isCloud(item.key)) item.key: item.value,
        ...values,
      },
      tag: tag,
      revision: old.revision + 1,
      synced: pendingUpload ? old.synced : old.revision + 1,
    ));
    return true;
  });
}

class PatientCarePreferences extends CarePreferences {
  PatientCarePreferences(this.account, this.patientId)
    : super(uid: account.uid, storage: account._storage);
  final CarePreferences account;
  final String patientId;

  @override
  String get photoOwner => '${account.uid}:$patientId';
  @override
  Future<String?> getString(String key) =>
      account.getString(CareKeys.forPatient(patientId, key));
  @override
  Future<void> setString(String key, String value) =>
      account.setString(CareKeys.forPatient(patientId, key), value);
}
