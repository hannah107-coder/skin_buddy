abstract final class PhotoReference {
  static const localPrefix = 'local-photo:';
  static const storagePrefix = 'storage-photo:';
  static final _local = RegExp(r'^local-photo:[0-9a-f]{64}$');
  static final _storage = RegExp(r'^storage-photo:[0-9a-f]{64}\.jpg$');

  static bool isLocalOnly(String value) => _local.hasMatch(value);
  static String? cloudFile(String value) =>
      _storage.hasMatch(value) ? value.substring(storagePrefix.length) : null;
  static bool unavailable(String value) =>
      isLocalOnly(value) || cloudFile(value) != null;
}
