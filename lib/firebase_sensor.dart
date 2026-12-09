import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class FirebaseSensorException implements Exception {
  const FirebaseSensorException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Only this node is read; no database writes or security-rule changes occur.
Uri firebaseSensorEndpoint(String databaseUrl) {
  final uri = Uri.tryParse(databaseUrl.trim());
  if (uri == null ||
      uri.scheme != 'https' ||
      !(uri.host.endsWith('.firebaseio.com') ||
          uri.host.endsWith('.firebasedatabase.app')) ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.hasPort && uri.port != 443)) {
    throw const FirebaseSensorException(
      '請設定有效的 Firebase Realtime Database HTTPS 網址。',
    );
  }
  if (![
    '',
    '/',
    '/current_sensor',
    '/current_sensor.json',
  ].contains(uri.path)) {
    throw const FirebaseSensorException('請使用資料庫根網址或 current_sensor.json 網址。');
  }
  return uri.replace(path: '/current_sensor.json');
}

class FirebaseSensorReading {
  const FirebaseSensorReading({
    required this.temperature,
    required this.receivedAt,
    this.updatedAt,
  });
  final double temperature;
  final DateTime receivedAt;
  final DateTime? updatedAt;

  bool isStale(DateTime now, Duration maxAge) =>
      updatedAt != null && now.difference(updatedAt!) > maxAge;

  factory FirebaseSensorReading.fromJson(Object? value, DateTime receivedAt) {
    if (value == null) {
      throw const FirebaseSensorException('Firebase 的 current_sensor 尚無資料。');
    }
    if (value is! Map<String, dynamic>) {
      throw const FirebaseSensorException('current_sensor 資料格式不正確。');
    }
    final raw = value['temperature'];
    final temperature = raw is num
        ? raw.toDouble()
        : raw is String
        ? double.tryParse(raw.trim())
        : null;
    if (temperature == null ||
        !temperature.isFinite ||
        temperature < 0 ||
        temperature > 100) {
      throw const FirebaseSensorException('Firebase 溫度必須是 0～100 之間的數字。');
    }
    DateTime? updatedAt;
    final timestamp = value['updatedAt'];
    if (timestamp != null) {
      final milliseconds = timestamp is int
          ? timestamp
          : timestamp is String
          ? int.tryParse(timestamp)
          : null;
      if (milliseconds == null ||
          milliseconds < 1577836800000 ||
          milliseconds > 4102444800000) {
        throw const FirebaseSensorException('updatedAt 必須是毫秒 Unix 時間戳記。');
      }
      updatedAt = DateTime.fromMillisecondsSinceEpoch(milliseconds).toLocal();
      if (updatedAt.isAfter(receivedAt.add(const Duration(minutes: 2)))) {
        throw const FirebaseSensorException('Firebase 更新時間超前，請確認裝置或手機時間。');
      }
    }
    return FirebaseSensorReading(
      temperature: temperature,
      receivedAt: receivedAt,
      updatedAt: updatedAt,
    );
  }
}

class FirebaseSensorSource {
  FirebaseSensorSource({
    required this.databaseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
    DateTime Function()? now,
  }) : _client = client ?? http.Client(),
       _now = now ?? DateTime.now;
  final String databaseUrl;
  final http.Client _client;
  final Duration timeout;
  final DateTime Function() _now;
  bool get isConfigured => databaseUrl.trim().isNotEmpty;

  Future<FirebaseSensorReading> fetch() async {
    if (!isConfigured) {
      throw const FirebaseSensorException('尚未設定 Firebase 資料庫網址。');
    }
    final endpoint = firebaseSensorEndpoint(databaseUrl);
    http.Response response;
    try {
      response = await _client
          .get(
            endpoint,
            headers: {
              'Accept': 'application/json',
              'Cache-Control': 'no-cache',
            },
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const FirebaseSensorException('Firebase 讀取逾時，請檢查網路後重試。');
    } on http.ClientException {
      throw const FirebaseSensorException('無法連線至 Firebase，請檢查網路。');
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const FirebaseSensorException('Firebase 拒絕讀取，需確認登入與資料讀取權限。');
    }
    if (response.statusCode != 200) {
      throw FirebaseSensorException(
        'Firebase 讀取失敗（HTTP ${response.statusCode}）。',
      );
    }
    Object? json;
    try {
      json = jsonDecode(response.body);
    } on FormatException {
      throw const FirebaseSensorException('Firebase 回傳了無法解析的資料。');
    }
    return FirebaseSensorReading.fromJson(json, _now());
  }

  void close() => _client.close();
}
