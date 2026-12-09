import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class CloudProblem implements Exception {
  const CloudProblem(this.code, this.message);
  final String code, message;
  @override
  String toString() => message;
}

typedef Snapshot = ({String tag, String? data});

class CloudSession {
  CloudSession(this.uid, this.email, this._id, this._refresh, this._expires);
  final String uid, email;
  String _id, _refresh;
  DateTime _expires;
  bool verified = false;
}

class CloudApi {
  CloudApi(this.apiKey, this.databaseUrl, this.bucket, {http.Client? client})
    : _client = client ?? http.Client();
  final String apiKey, databaseUrl, bucket;
  final http.Client _client;
  static const photoLimit = 5 * 1024 * 1024;
  static const dataLimit = 8 * 1024 * 1024;
  static final photoName = RegExp(r'^[0-9a-f]{64}\.jpg$');

  Future<http.Response> _request(
    String method,
    Uri uri, {
    Map<String, String> headers = const {},
    List<int>? bytes,
    int limit = 2 * dataLimit + 256 * 1024,
  }) async {
    final request = http.Request(method, uri)..followRedirects = false;
    request.headers.addAll(headers);
    if (bytes != null) request.bodyBytes = bytes;
    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 30));
    final data = await _readLimited(
      response.stream,
      limit,
    ).timeout(const Duration(seconds: 30));
    return http.Response.bytes(
      data,
      response.statusCode,
      headers: response.headers,
    );
  }

  Future<Uint8List> _readLimited(Stream<List<int>> stream, int limit) async {
    final data = BytesBuilder(copy: false);
    await for (final bytes in stream.timeout(const Duration(seconds: 20))) {
      if (data.length + bytes.length > limit) {
        throw const CloudProblem('LIMIT', '資料量超過這版的同步上限，本機紀錄已保留。');
      }
      data.add(bytes);
    }
    return data.takeBytes();
  }

  static Map<String, dynamic> _object(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String? code;
      try {
        code =
            (jsonDecode(utf8.decode(response.bodyBytes))
                    as Map)['error']['message']
                as String?;
      } catch (_) {}
      throw CloudProblem(
        code?.split(' : ').first ?? 'HTTP_${response.statusCode}',
        switch (code?.split(' : ').first) {
          'INVALID_LOGIN_CREDENTIALS' ||
          'EMAIL_NOT_FOUND' ||
          'INVALID_PASSWORD' => '信箱或密碼不正確。',
          'EMAIL_EXISTS' => '這個信箱已註冊，請登入或重設密碼。',
          'INVALID_EMAIL' => '請填寫有效的電子郵件地址。',
          'WEAK_PASSWORD' ||
          'PASSWORD_DOES_NOT_MEET_REQUIREMENTS' => '密碼不符合要求，請換成更長且不容易猜到的密碼。',
          'TOO_MANY_ATTEMPTS_TRY_LATER' => '嘗試次數過多，請稍後再試。',
          'OPERATION_NOT_ALLOWED' => 'Firebase 尚未啟用電子郵件／密碼登入。',
          'TOKEN_EXPIRED' ||
          'INVALID_REFRESH_TOKEN' ||
          'USER_DISABLED' ||
          'USER_NOT_FOUND' => '登入已失效，請登出後重新登入。',
          _ => '無法完成登入服務操作。請檢查設定或稍後再試。',
        },
      );
    }
    return (jsonDecode(utf8.decode(response.bodyBytes)) as Map)
        .cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> _auth(
    String action,
    Map<String, Object> data,
  ) async {
    if (apiKey.isEmpty) {
      throw const CloudProblem('CONFIG', '請先填入 Firebase Web API Key。');
    }
    return _object(
      await _request(
        'POST',
        Uri.https('identitytoolkit.googleapis.com', '/v1/accounts:$action', {
          'key': apiKey,
        }),
        headers: {'content-type': 'application/json'},
        bytes: utf8.encode(jsonEncode(data)),
        limit: 128 * 1024,
      ),
    );
  }

  Future<CloudSession> login(
    String email,
    String password, {
    bool create = false,
  }) async {
    final row = await _auth(create ? 'signUp' : 'signInWithPassword', {
      'email': email,
      'password': password,
      'returnSecureToken': true,
    });
    final uid = row['localId'] as String;
    if (!RegExp(r'^[\w-]{1,128}$').hasMatch(uid)) {
      throw const CloudProblem('UID', '帳號的資料識別格式不符合要求。');
    }
    final session = CloudSession(
      uid,
      row['email'] as String,
      row['idToken'] as String,
      row['refreshToken'] as String,
      _expiry(row['expiresIn']),
    );
    await verify(session);
    return session;
  }

  DateTime _expiry(Object? value) =>
      DateTime.now().add(Duration(seconds: int.tryParse('$value') ?? 3600));

  Future<String> token(CloudSession session, {bool refresh = false}) async {
    if (!refresh &&
        DateTime.now()
            .add(const Duration(minutes: 1))
            .isBefore(session._expires)) {
      return session._id;
    }
    final value = await _request(
      'POST',
      Uri.https('securetoken.googleapis.com', '/v1/token', {'key': apiKey}),
      headers: {'content-type': 'application/x-www-form-urlencoded'},
      bytes: utf8.encode(
        'grant_type=refresh_token&refresh_token=${Uri.encodeQueryComponent(session._refresh)}',
      ),
      limit: 128 * 1024,
    );
    final row = _object(value);
    if (row['user_id'] != session.uid) {
      throw const CloudProblem('UID', '登入已失效，請重新登入。');
    }
    session._id = row['id_token'] as String;
    session._refresh = row['refresh_token'] as String;
    session._expires = _expiry(row['expires_in']);
    return session._id;
  }

  Future<bool> verify(CloudSession session) async {
    final row = await _auth('lookup', {'idToken': await token(session)});
    final user = (row['users'] as List).single as Map;
    final verified =
        user['localId'] == session.uid && user['emailVerified'] == true;
    if (verified && !session.verified) await token(session, refresh: true);
    session.verified = verified;
    return verified;
  }

  Future<void> sendVerification(CloudSession session) async {
    await _auth('sendOobCode', {
      'requestType': 'VERIFY_EMAIL',
      'idToken': await token(session),
    });
  }

  Future<void> resetPassword(String email) async {
    try {
      await _auth('sendOobCode', {
        'requestType': 'PASSWORD_RESET',
        'email': email,
      });
    } on CloudProblem catch (error) {
      if (error.code != 'EMAIL_NOT_FOUND') rethrow;
    }
  }

  Future<Uri> _db(CloudSession s) async {
    _requireVerified(s);
    final root = Uri.parse(databaseUrl);
    if (root.scheme != 'https' ||
        root.userInfo.isNotEmpty ||
        (root.path.isNotEmpty && root.path != '/') ||
        root.hasQuery ||
        root.hasFragment ||
        root.hasPort ||
        !(root.host.endsWith('.firebaseio.com') ||
            root.host.endsWith('.firebasedatabase.app'))) {
      throw const CloudProblem('CONFIG', 'Firebase 資料庫網址不正確。');
    }
    return root.replace(
      pathSegments: ['skinBuddyPrivateV1', s.uid, 'snapshot.json'],
      queryParameters: {'auth': await token(s)},
    );
  }

  Future<Snapshot> fetch(CloudSession session) async {
    final response = await _request(
      'GET',
      await _db(session),
      headers: {'X-Firebase-ETag': 'true'},
    );
    if (response.statusCode != 200 || response.headers['etag'] == null) {
      throw const CloudProblem('DATABASE', '無法讀取雲端紀錄。請確認登入及資料庫規則。');
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded != null &&
        (decoded is! Map ||
            decoded['version'] != 1 ||
            decoded['payload'] is! String)) {
      throw const CloudProblem('FORMAT', '雲端紀錄格式不符，沒有覆寫本機資料。');
    }
    return (
      tag: response.headers['etag']!,
      data: decoded == null ? null : decoded['payload'] as String,
    );
  }

  Future<Snapshot> publish(
    CloudSession session,
    String data,
    String tag,
  ) async {
    if (utf8.encode(data).length > dataLimit) {
      throw const CloudProblem('LIMIT', '紀錄已超過這版的雲端容量上限，本機紀錄已保留。');
    }
    final response = await _request(
      'PUT',
      await _db(session),
      headers: {
        'if-match': tag,
        'X-Firebase-ETag': 'true',
        'content-type': 'application/json',
      },
      bytes: utf8.encode(jsonEncode({'version': 1, 'payload': data})),
    );
    if (response.statusCode == 412) {
      throw const CloudProblem('CONFLICT', '雲端已有其他版本，本機變更已保留。請到「帳號與雲端」處理。');
    }
    if (response.statusCode != 200) {
      throw const CloudProblem('DATABASE', '無法上傳紀錄。請確認 Firebase 資料庫規則。');
    }
    final nextTag = response.headers['etag'];
    if (nextTag == null) {
      final actual = await fetch(session);
      if (actual.data != data) {
        throw const CloudProblem('CONFLICT', '雲端版本已更新，本機變更仍保留。');
      }
      return actual;
    }
    return (tag: nextTag, data: data);
  }

  Uri _photo(CloudSession s, String name, {bool upload = false}) {
    _requireVerified(s);
    if (!RegExp(r'^[a-z0-9][a-z0-9.-]+$').hasMatch(bucket)) {
      throw const CloudProblem('BUCKET', '尚未設定私人照片的 Cloud Storage bucket。');
    }
    if (!photoName.hasMatch(name)) {
      throw const FormatException('Invalid image ID');
    }
    final object = 'skinBuddyPrivateV1/${s.uid}/$name';
    return Uri(
      scheme: 'https',
      host: 'firebasestorage.googleapis.com',
      pathSegments: ['v0', 'b', bucket, 'o', if (!upload) object],
      queryParameters: upload ? {'name': object} : {'alt': 'media'},
    );
  }

  Future<Uint8List> downloadPhoto(CloudSession session, String name) async {
    final response = await _request(
      'GET',
      _photo(session, name),
      headers: {'Authorization': 'Firebase ${await token(session)}'},
      limit: photoLimit,
    );
    if (response.statusCode != 200) {
      throw const CloudProblem('STORAGE', '無法取回照片，請確認 Cloud Storage 設定與權限。');
    }
    return response.bodyBytes;
  }

  Future<void> uploadPhoto(
    CloudSession session,
    String name,
    Uint8List bytes,
  ) async {
    final idToken = await token(session);
    final boundary = 'skinbuddy-${name.substring(0, 40)}';
    final body = BytesBuilder(copy: false)
      ..add(
        utf8.encode(
          '--$boundary\r\nContent-Type: application/json; charset=utf-8\r\n\r\n'
          '${jsonEncode({'name': 'skinBuddyPrivateV1/${session.uid}/$name', 'contentType': 'image/jpeg'})}\r\n'
          '--$boundary\r\nContent-Type: image/jpeg\r\n\r\n',
        ),
      )
      ..add(bytes)
      ..add(utf8.encode('\r\n--$boundary--\r\n'));
    final response = await _request(
      'POST',
      _photo(session, name, upload: true),
      headers: {
        'Authorization': 'Firebase $idToken',
        'X-Goog-Upload-Protocol': 'multipart',
        'content-type': 'multipart/related; boundary=$boundary',
      },
      bytes: body.takeBytes(),
      limit: 128 * 1024,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const CloudProblem('STORAGE', '照片未能上傳，請確認 Cloud Storage 設定與權限。');
    }
  }

  void _requireVerified(CloudSession session) {
    if (!session.verified) {
      throw const CloudProblem('UNVERIFIED', '驗證電子郵件後才可同步照護資料。');
    }
  }

  void close() => _client.close();
}
