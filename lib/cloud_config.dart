abstract final class CloudConfig {
  // Firebase Console → Project settings → General. These are client values.
  static const apiKey = String.fromEnvironment(
    'SKIN_BUDDY_FIREBASE_API_KEY',
    defaultValue: '',
  );
  static const databaseUrl = String.fromEnvironment(
    'SKIN_BUDDY_CLOUD_DATABASE_URL',
  );
  // A bucket name only, without gs://.
  static const bucket = String.fromEnvironment(
    'SKIN_BUDDY_FIREBASE_BUCKET',
    defaultValue: '',
  );
  static bool get enabled => apiKey.isNotEmpty && databaseUrl.isNotEmpty;
}
