import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'care_platform_stub.dart'
    if (dart.library.ui) 'care_platform_flutter.dart';
import 'care_preferences.dart';
import 'cloud_api.dart';
import 'photo_reference.dart';

class CareCloudSync {
  CareCloudSync(
    this.api,
    this.session,
    this.prefs, {
    this.photoRoot = photoSupportDirectory,
  });
  final CloudApi api;
  final CloudSession session;
  final CarePreferences prefs;
  final Future<Directory> Function() photoRoot;
  bool get syncsPhotos => api.bucket.trim().isNotEmpty;

  static const _conflict = CloudProblem(
    'CONFLICT',
    '另一部手機已更新雲端，這部手機的變更仍保留。請先在原本編輯的裝置確認紀錄；系統不會覆寫任一版本。',
  );
  static const _reload = CloudProblem('RELOAD', '雲端有更新的紀錄。請登出並重新登入以讀取。');

  Map<String, String> _cloudValues(CareState state) => {
    for (final entry in state.values.entries)
      if (CareKeys.isCloud(entry.key)) entry.key: entry.value,
  };

  Map<String, String> _decode(String? payload) {
    if (payload == null) return {};
    if (utf8.encode(payload).length > CloudApi.dataLimit) {
      throw const CloudProblem('FORMAT', '雲端紀錄超過此版本可讀取的大小。');
    }
    final parsed = (jsonDecode(payload) as Map).cast<String, String>();
    validateFamilyPayload(parsed);
    return parsed;
  }

  Future<Map<String, String>> _mapRecords(
    Map<String, String> source,
    Future<String?> Function(String?, String?) photo,
  ) async {
    final result = <String, String>{};
    Future<void> mapPhoto(
      Object? row,
      String? patient, {
      required bool requiredPhoto,
    }) async {
      final fields = row as Map<String, dynamic>;
      final path = fields['photo'] as String?;
      if (requiredPhoto && (path == null || path.isEmpty)) {
        throw const CloudProblem('PHOTO', '有皮膚紀錄缺少照片；紀錄原樣保留。');
      }
      fields['photo'] = await photo(path, patient);
    }

    validateFamilyPayload(source);
    for (final key in source.keys.toList()..sort()) {
      final value = source[key]!;
      if (key == CareKeys.patients) {
        result[key] = value;
        continue;
      }
      final domain = CareKeys.unscoped(key);
      final patient = CareKeys.patientOf(key);
      final decoded = jsonDecode(value);
      if (domain == CareKeys.log) {
        final log = decoded as Map<String, dynamic>;
        for (final entry in log['observations'] as List) {
          await mapPhoto(entry, patient, requiredPhoto: true);
        }
        for (final rows in (log['checks'] as Map).values) {
          for (final entry in rows as List) {
            if (entry is! Map) {
              throw const FormatException('Invalid care check');
            }
          }
        }
        final notes = log['handoffs'];
        if (notes != null &&
            (notes is! Map || notes.values.any((entry) => entry is! Map))) {
          throw const FormatException('Invalid handoff notes');
        }
      } else if (domain == CareKeys.settings) {
        if (decoded is! Map) throw const FormatException('Invalid settings');
      } else {
        for (final entry in decoded as List) {
          if (entry is! Map) throw const FormatException('Invalid record');
          if (domain == CareKeys.food) {
            await mapPhoto(entry, patient, requiredPhoto: false);
          }
        }
      }
      result[key] = jsonEncode(decoded);
    }
    return result;
  }

  Directory _accountPhotos(Directory root, [String? patient]) => Directory(
    patient == null
        ? '${root.path}/skin_buddy_cloud/${session.uid}'
        : '${root.path}/skin_buddy_family_photos/${session.uid}/$patient',
  );

  bool _jpeg(Uint8List bytes) =>
      bytes.length >= 4 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[bytes.length - 2] == 0xff &&
      bytes.last == 0xd9;

  Future<Uint8List> _localPhoto(
    String name,
    Directory root,
    String? patient,
  ) async {
    final file = File(name).absolute;
    final parent = await file.parent.resolveSymbolicLinks();
    final dirs = [
      _accountPhotos(root, patient),
      if (patient == null || patient == PatientProfile.first.id) ...[
        Directory('${root.path}/care_photos'),
        _accountPhotos(root),
      ],
    ];
    var allowed = false;
    for (final dir in dirs) {
      if (await dir.exists() && parent == await dir.resolveSymbolicLinks()) {
        allowed = true;
        break;
      }
    }
    if (!allowed ||
        await FileSystemEntity.type(file.path, followLinks: false) !=
            FileSystemEntityType.file ||
        await file.length() > CloudApi.photoLimit) {
      throw const CloudProblem('PHOTO', '有照片找不到、過大或無法讀取，原始紀錄仍保留。');
    }
    final bytes = await file.readAsBytes();
    if (!_jpeg(bytes) || bytes.length > CloudApi.photoLimit) {
      throw const CloudProblem('PHOTO', '有照片不是有效的 JPEG，或超過 5 MiB。');
    }
    return bytes;
  }

  String _deviceReference(String path) {
    // Native captures use random filenames. The reference contains neither
    // the filename nor the path and never reads image bytes.
    final name = File(path).uri.pathSegments.last;
    final id = sha256.convert(utf8.encode('${session.uid}\n$name'));
    return '${PhotoReference.localPrefix}$id';
  }

  Future<void> _restore(Snapshot remote, CareState before) async {
    Directory? root;
    final decoded = _decode(remote.data);
    final received = <String, String>{};
    final oldStoragePatients = <String?>{};
    if (!syncsPhotos) {
      await _mapRecords(decoded, (name, patient) async {
        if (name != null && CloudApi.photoName.hasMatch(name)) {
          oldStoragePatients.add(patient ?? PatientProfile.first.id);
        }
        return name;
      });
    }
    String scope(String? patient, String name) =>
        '${patient ?? PatientProfile.first.id}/$name';
    // Keep the original photo on the capturing phone when another phone
    // edits its text. Match the reference, not just the observation ID.
    await _mapRecords(_cloudValues(before), (path, patient) async {
      if (path == null ||
          path.isEmpty ||
          PhotoReference.unavailable(path) ||
          !await File(path).exists()) {
        return path;
      }
      received[scope(patient, _deviceReference(path))] = path;
      if (oldStoragePatients.contains(patient ?? PatientProfile.first.id)) {
        try {
          final bytes = await _localPhoto(
            path,
            root ??= await photoRoot(),
            patient,
          );
          received[scope(patient, '${sha256.convert(bytes)}.jpg')] = path;
        } on FileSystemException {
          // A missing local photo must not stop restoring text.
        } on CloudProblem {
          // The paid reference can still be retained without a local image.
        }
      }
      return path;
    });
    final restored = await _mapRecords(decoded, (name, patient) async {
      if (name == null || name.isEmpty) return null;
      final key = scope(patient, name);
      if (received[key] case final existing?) return existing;
      if (PhotoReference.isLocalOnly(name)) return name;
      if (!CloudApi.photoName.hasMatch(name)) {
        throw const CloudProblem('PHOTO', '雲端照片格式不相容。');
      }
      if (!syncsPhotos) return '${PhotoReference.storagePrefix}$name';
      final dir = _accountPhotos(root ??= await photoRoot(), patient);
      await dir.create(recursive: true);
      final file = File('${dir.path}/$name');
      if (await file.exists() &&
          await file.length() <= CloudApi.photoLimit &&
          '${sha256.convert(await file.readAsBytes())}.jpg' == name) {
        return received[key] = file.path;
      }
      final bytes = await api.downloadPhoto(session, name);
      if (!_jpeg(bytes) || '${sha256.convert(bytes)}.jpg' != name) {
        throw const CloudProblem('PHOTO', '雲端照片校驗失敗，現有紀錄仍保留。');
      }
      final pending = File('${file.path}.partial');
      await pending.writeAsBytes(bytes, flush: true);
      await pending.rename(file.path);
      return received[key] = file.path;
    });
    if (!await prefs.replaceCloudValues(before, restored, remote.tag)) {
      throw _conflict;
    }
  }

  /// Run before mounting the account's home; never replace a live editing form.
  Future<bool> open() async {
    final before = await prefs.snapshot();
    final remote = await api.fetch(session);
    if (remote.tag != before.tag) {
      if (before.revision != before.synced) throw _conflict;
      // A previous backup going missing should not erase a usable local copy.
      if (remote.data == null &&
          before.tag != null &&
          _cloudValues(before).isNotEmpty) {
        throw _conflict;
      }
      await _restore(remote, before);
    }
    return remote.data == null && _cloudValues(await prefs.snapshot()).isEmpty;
  }

  Future<void> importGuest(Map<String, String> values) async {
    final prior = await prefs.snapshot();
    final remote = await api.fetch(session);
    if (remote.data != null ||
        remote.tag != prior.tag ||
        _cloudValues(prior).isNotEmpty ||
        !await prefs.replaceCloudValues(
          prior,
          values,
          remote.tag,
          pendingUpload: true,
        )) {
      throw _conflict;
    }
  }

  /// Push an immutable local revision; a concurrent write remains pending.
  Future<bool> push() async {
    final before = await prefs.snapshot();
    final remote = await api.fetch(session);
    if (before.revision == before.synced) {
      if (before.tag != remote.tag) throw _reload;
      return false;
    }
    final unchangedBase = before.tag == remote.tag;
    final priorPhotos = <String>{};
    final storagePatients = <String?>{};
    await _mapRecords(_decode(remote.data), (name, patient) async {
      if (name != null && CloudApi.photoName.hasMatch(name)) {
        priorPhotos.add(name);
        storagePatients.add(patient ?? PatientProfile.first.id);
      }
      return name;
    });
    Directory? root;
    final uploaded = <String>{...priorPhotos};
    final hashes = <String, String>{};
    final mapped = await _mapRecords(_cloudValues(before), (
      path,
      patient,
    ) async {
      if (path == null || path.isEmpty) return null;
      if (PhotoReference.isLocalOnly(path)) return path;
      if (PhotoReference.cloudFile(path) case final previous?) return previous;
      final scope = '$patient/$path';
      if (hashes[scope] case final existing?) return existing;
      if (!syncsPhotos) {
        if (storagePatients.contains(patient ?? PatientProfile.first.id)) {
          try {
            final original = await _localPhoto(
              path,
              root ??= await photoRoot(),
              patient,
            );
            final previous = '${sha256.convert(original)}.jpg';
            if (priorPhotos.contains(previous)) return hashes[scope] = previous;
          } on FileSystemException {
            // A missing local photo never blocks text sync in free mode.
          } on CloudProblem {
            // A photo outside the app folder is also never uploaded.
          }
        }
        return hashes[scope] = _deviceReference(path);
      }
      final bytes = await _localPhoto(
        path,
        root ??= await photoRoot(),
        patient,
      );
      final name = '${sha256.convert(bytes)}.jpg';
      if (uploaded.add(name) && unchangedBase) {
        await api.uploadPhoto(session, name, bytes);
      }
      return hashes[scope] = name;
    });
    final payload = jsonEncode(mapped);
    final published = remote.data == payload
        ? remote
        : await api.publish(
            session,
            payload,
            unchangedBase ? remote.tag : throw _conflict,
          );
    await prefs.acknowledge(published.tag, before.revision);
    return (await prefs.snapshot()).revision != before.revision;
  }

  Future<bool> get hasPending async {
    final state = await prefs.snapshot();
    return state.revision != state.synced;
  }
}
