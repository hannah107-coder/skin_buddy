import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'care_storage.dart';

CareLocalStorage openCareStorage() => _DeviceCareStorage();
Future<Directory> photoSupportDirectory() => getApplicationSupportDirectory();

class _DeviceCareStorage implements CareLocalStorage {
  final _prefs = SharedPreferencesAsync();
  @override
  Future<String?> getString(String key) => _prefs.getString(key);
  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);
}
