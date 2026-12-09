import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:skin_buddy/care_preferences.dart';
import 'package:skin_buddy/care_reminders.dart';
import 'package:skin_buddy/care_storage.dart';
import 'package:skin_buddy/cloud_api.dart';
import 'package:skin_buddy/cloud_sync.dart';

class MemoryStorage implements CareLocalStorage {
  final values = <String, String>{};
  @override
  Future<String?> getString(String key) async => values[key];
  @override
  Future<void> setString(String key, String value) async => values[key] = value;
}

class FakeCloud extends CloudApi {
  FakeCloud({String bucket = 'test-bucket'}) : super('', '', bucket);
  final snapshots = <String, Snapshot>{};
  final photos = <String, Uint8List>{};
  var revision = 0;

  @override
  Future<Snapshot> fetch(CloudSession session) async =>
      snapshots[session.uid] ?? (tag: 'empty', data: null);

  @override
  Future<Snapshot> publish(
    CloudSession session,
    String data,
    String tag,
  ) async {
    if ((await fetch(session)).tag != tag) {
      throw const CloudProblem('CONFLICT', 'stale');
    }
    return snapshots[session.uid] = (tag: 'v${++revision}', data: data);
  }

  @override
  Future<void> uploadPhoto(
    CloudSession session,
    String name,
    Uint8List bytes,
  ) async {
    photos['${session.uid}/$name'] = bytes;
  }

  @override
  Future<Uint8List> downloadPhoto(CloudSession session, String name) async =>
      photos['${session.uid}/$name']!;
}

void check(bool actual, String message) {
  if (!actual) throw StateError(message);
}

String observation(String note, String photo) => jsonEncode({
  'observations': [
    {'id': 'same-id', 'site': '左手肘', 'photo': photo},
  ],
  'checks': {
    '2026-12-09': [
      {'completedBy': '甲'},
    ],
  },
  'handoffs': {
    '2026-12-09': {'note': note, 'by': '甲', 'at': '2026-12-09T10:00:00Z'},
  },
});

Map unpack(String? raw) => jsonDecode(raw!) as Map;
String note(String? raw) =>
    unpack(raw)['handoffs']['2026-12-09']['note'] as String;
String path(String? raw) => unpack(raw)['observations'][0]['photo'] as String;

Future<void> main() async {
  final memory = MemoryStorage();
  final api = FakeCloud();
  final parent = await Directory.systemTemp.createTemp(
    'skin-buddy-family-check',
  );
  final oldDevice = await Directory('${parent.path}/old').create();
  final newDevice = await Directory('${parent.path}/new').create();
  try {
    final session = CloudSession(
      'accountA',
      'test@example.com',
      '',
      '',
      DateTime.now(),
    );
    final account = CarePreferences(uid: session.uid, storage: memory);
    final guest = CarePreferences(storage: memory);
    await guest.setString(CareKeys.food, '[{"food":"訪客食物"}]');
    await account.setString(CareKeys.food, '[{"food":"舊版食物"}]');
    final sync = CareCloudSync(
      api,
      session,
      account,
      photoRoot: () async => oldDevice,
    );
    final first = PatientCarePreferences(account, PatientProfile.first.id);
    await account.replaceCloudValues(
      await account.snapshot(),
      {CareKeys.food: '[{"food":"舊版食物"}]'},
      'empty',
      pendingUpload: true,
    );
    await account.prepareFamily();
    await account.prepareFamily();
    check(
      (await account.snapshot()).values[CareKeys.food] == null,
      'Legacy data was not migrated',
    );
    check(
      (await first.getString(CareKeys.food))!.contains('舊版食物'),
      'Legacy record did not move into patient 1',
    );
    final second = await account.savePatient('弟弟');
    await account.savePatient('阿嬤', id: first.patientId);
    final other = PatientCarePreferences(account, second.id);
    check(
      await other.getString(CareKeys.food) == null,
      'New patient inherited existing data',
    );
    await other.setString(CareKeys.food, '[{"food":"另一位患者的食物"}]');
    await other.setString('skin_buddy.temperature_site', '右手肘');
    final firstDir = await Directory(
      '${oldDevice.path}/skin_buddy_family_photos/${session.uid}/${first.patientId}',
    ).create(recursive: true);
    final otherDir = await Directory(
      '${oldDevice.path}/skin_buddy_family_photos/${session.uid}/${other.patientId}',
    ).create(recursive: true);
    final photoA = await File('${firstDir.path}/img.jpg')
        .writeAsBytes([255, 216, 1, 255, 217]);
    final photoB = await File('${otherDir.path}/img.jpg')
        .writeAsBytes([255, 216, 2, 255, 217]);
    await first.setString(CareKeys.log, observation('第一位的交接', photoA.path));
    await other.setString(CareKeys.log, observation('第二位的交接', photoB.path));
    await sync.push();
    check(api.photos.length == 2, 'Both patient photo paths did not upload');
    check(
      (await guest.getString(CareKeys.food))!.contains('訪客食物'),
      'Guest copy changed',
    );

    final changed = CarePreferences(uid: session.uid, storage: MemoryStorage());
    final restored = CareCloudSync(
      api,
      session,
      changed,
      photoRoot: () async => newDevice,
    );
    check(!await restored.open(), 'New device did not see remote data');
    check(
      (await changed.patients()).map((p) => p.name).join('/') == '阿嬤/弟弟',
      'Patient names did not sync',
    );
    final newFirst = PatientCarePreferences(changed, first.patientId);
    final newSecond = PatientCarePreferences(changed, other.patientId);
    final one = await newFirst.getString(CareKeys.log),
        two = await newSecond.getString(CareKeys.log);
    check(
      note(one) == '第一位的交接' && note(two) == '第二位的交接',
      'Handoff notes crossed patient records',
    );
    check(
      (await File(path(one)).readAsBytes())[2] == 1 &&
          (await File(path(two)).readAsBytes())[2] == 2,
      'Photos crossed patient records',
    );
    check(
      await newSecond.getString('skin_buddy.temperature_site') == null,
      'Device-only preferences uploaded',
    );
    final otherAccount = CarePreferences(uid: 'accountB', storage: memory);
    check(
      await PatientCarePreferences(
            otherAccount,
            first.patientId,
          ).getString(CareKeys.log) ==
          null,
      'Data crossed account IDs',
    );

    await newFirst.setString(CareKeys.food, '[{"food":"新手機已上傳"}]');
    await restored.push();
    await other.setString(CareKeys.food, '[{"food":"舊手機未上傳"}]');
    try {
      await sync.push();
      throw StateError('Conflict did not stop stale write');
    } on CloudProblem catch (e) {
      check(
        e.code == 'CONFLICT' && await sync.hasPending,
        'Conflict lost pending record',
      );
    }
    final defaults = CareSettings.defaults.copyWith(
      remindersEnabled: true,
      moisturizers: [const CareReminder('a', '乳液', 480)],
    );
    final plan = makeFamilyReminderPlan([
      (name: '阿嬤', settings: defaults),
      (name: '弟弟', settings: defaults),
    ]);
    check(
      plan.map((p) => p.id).toSet().length == plan.length &&
          plan.any((p) => p.title.startsWith('阿嬤')) &&
          plan.any((p) => p.title.startsWith('弟弟')),
      'Patient alarms are not distinguishable',
    );
    stdout.writeln(
      'Family checks passed: migration, patient isolation, photo and handoff restore, guest/account separation, concurrent writes, reminder labels.',
    );
  } finally {
    api.close();
    await parent.delete(recursive: true);
  }
}
