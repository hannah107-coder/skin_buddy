abstract interface class CareLocalStorage {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
}
