import 'dart:convert';
import 'dart:io';

import 'package:skin_buddy/care_preferences.dart';
import 'package:skin_buddy/cloud_api.dart';
import 'package:skin_buddy/cloud_sync.dart';
import 'package:skin_buddy/photo_reference.dart';

import 'check_family.dart' as fixtures;

Future<void> main() async {
  final api = fixtures.FakeCloud(bucket: '');
  final uid = 'freeAccount';
  final session = CloudSession(uid, 'test@example.com', '', '', DateTime.now());
  final disk = await Directory.systemTemp.createTemp('skin-buddy-spark');
  final firstDisk = await Directory('${disk.path}/first').create();
  final secondDisk = await Directory('${disk.path}/second').create();
  final first = CarePreferences(uid: uid, storage: fixtures.MemoryStorage());
  final second = CarePreferences(uid: uid, storage: fixtures.MemoryStorage());
  final firstSync = CareCloudSync(
    api,
    session,
    first,
    photoRoot: () async => firstDisk,
  );
  final secondSync = CareCloudSync(
    api,
    session,
    second,
    photoRoot: () async => secondDisk,
  );
  const patient = PatientProfile.first;
  final firstPatient = PatientCarePreferences(first, patient.id);
  final secondPatient = PatientCarePreferences(second, patient.id);
  final cloudLog = CareKeys.forPatient(patient.id, CareKeys.log);
  try {
    fixtures.check(await firstSync.open(), 'New free account must be empty');
    fixtures.check(
      !firstSync.syncsPhotos,
      'Empty bucket must disable photo uploads',
    );
    final photoFolder = await Directory(
      '${firstDisk.path}/skin_buddy_family_photos/$uid/${patient.id}',
    ).create(recursive: true);
    final skin = await File('${photoFolder.path}/skin.jpg')
        .writeAsBytes([255, 216, 11, 255, 217]);
    final food = '${photoFolder.path}/missing.jpg';
    await firstPatient.setString(
      CareKeys.log,
      fixtures.observation('原手機的交接', skin.path),
    );
    await firstPatient.setString(
      CareKeys.food,
      jsonEncode([
        {'food': '早餐', 'photo': food},
      ]),
    );
    await firstSync.push();
    final payload = (await api.fetch(session)).data!;
    final remotePath = fixtures.path(
      fixtures.unpack(payload)[cloudLog] as String,
    );
    fixtures.check(
      PhotoReference.isLocalOnly(remotePath) &&
          !payload.contains('skin.jpg') &&
          !payload.contains('missing.jpg') &&
          api.photos.isEmpty,
      'Photo byte/file/path leaked or blocked text',
    );
    fixtures.check(
      fixtures.path(await firstPatient.getString(CareKeys.log)) == skin.path &&
          await skin.exists(),
      'Publishing text modified the on-device photo',
    );

    await secondSync.open();
    final secondLog = await secondPatient.getString(CareKeys.log);
    fixtures.check(
      fixtures.note(secondLog) == '原手機的交接' &&
          PhotoReference.unavailable(fixtures.path(secondLog)),
      'Other phone lost text or got original photo',
    );
    final foodOnSecond =
        jsonDecode((await secondPatient.getString(CareKeys.food))!) as List;
    fixtures.check(
      foodOnSecond.single['food'] == '早餐' &&
          PhotoReference.unavailable(foodOnSecond.single['photo'] as String),
      'Food text not synced',
    );
    await secondPatient.setString(
      CareKeys.log,
      fixtures.observation('第二台修改交接', fixtures.path(secondLog)),
    );
    await secondSync.push();
    await firstSync.open();
    final updated = await firstPatient.getString(CareKeys.log);
    fixtures.check(
      fixtures.note(updated) == '第二台修改交接' &&
          fixtures.path(updated) == skin.path,
      'New remote text dropped the local picture',
    );
    fixtures.check(api.photos.isEmpty, 'Storage was unexpectedly used');

    // If this account once used Storage, its existing cloud reference remains
    // intact when viewing and changing metadata without an active bucket.
    final state = await api.fetch(session);
    final map = fixtures.unpack(state.data).cast<String, String>();
    final oldName = '${'1' * 64}.jpg';
    map[cloudLog] = fixtures.observation('舊備份', oldName);
    await api.publish(session, jsonEncode(map), state.tag);
    await secondSync.open();
    final oldLog = (await secondPatient.getString(CareKeys.log))!;
    fixtures.check(
      PhotoReference.cloudFile(fixtures.path(oldLog)) == oldName,
      'Old cloud reference lost on restore',
    );
    await secondPatient.setString(
      CareKeys.log,
      fixtures.observation('舊備份文字修改', fixtures.path(oldLog)),
    );
    await secondSync.push();
    final oldRemote =
        fixtures.unpack((await api.fetch(session)).data)[cloudLog] as String;
    fixtures.check(
      fixtures.path(oldRemote) == oldName,
      'Existing cloud photo lost during free text edit',
    );
    stdout.writeln(
      'Spark checks passed: text sync with photos present/missing, no Storage calls, local photos retained, legacy photo references preserved.',
    );
  } finally {
    api.close();
    await disk.delete(recursive: true);
  }
}
