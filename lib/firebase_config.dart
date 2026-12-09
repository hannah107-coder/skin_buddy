/// Firebase Realtime Database 的根網址；也可使用 --dart-define 傳入。
/// 請填入你自己的資料庫網址，網址不包含金鑰或 auth 參數。
abstract final class FirebaseSensorConfig {
  static const databaseUrl = String.fromEnvironment(
    'FIREBASE_DATABASE_URL',
    defaultValue: 'https://atopic-dermatitis-30871-default-rtdb.asia-southeast1.firebasedatabase.app',
  );
  static const refreshInterval = Duration(seconds: 5);
  static const staleAfter = Duration(minutes: 2);
}
