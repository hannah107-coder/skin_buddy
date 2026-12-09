import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skin_buddy/cloud_api.dart';

void check(bool ok, String reason) {
  if (!ok) throw StateError(reason);
}

Future<void> expectCode(String code, Future<Object?> Function() action) async {
  try {
    await action();
  } on CloudProblem catch (error) {
    check(error.code == code, 'Expected $code; got ${error.code}');
    return;
  }
  throw StateError('Expected failure $code');
}

Future<void> main() async {
  bool emailVerified = false;
  String tag = '"null_etag"';
  String data = 'null';
  var accountRequests = 0, dataRequests = 0, refreshes = 0;
  final jpg = Uint8List.fromList([255, 216, 255, 217]);
  final name = '${'a' * 64}.jpg';
  final client = MockClient((request) async {
    final url = request.url;
    if (url.host == 'identitytoolkit.googleapis.com') {
      accountRequests++;
      final body = jsonDecode(request.body) as Map;
      check(url.queryParameters['key'] == 'test-key', 'Missing API key');
      check(request.method == 'POST', 'Auth requests must use POST');
      if (url.path == '/v1/accounts:signUp') {
        check(
          body['email'] == 'test@example.com' &&
              body['returnSecureToken'] == true,
          'Unexpected signup payload',
        );
        return http.Response(
          jsonEncode({
            'localId': 'abc123',
            'email': 'test@example.com',
            'idToken': 'unverified',
            'refreshToken': 'refresh',
            'expiresIn': '3600',
          }),
          200,
        );
      } else if (url.path == '/v1/accounts:lookup') {
        return http.Response(
          jsonEncode({
            'users': [
              {'localId': 'abc123', 'emailVerified': emailVerified},
            ],
          }),
          200,
        );
      } else if (url.path == '/v1/accounts:sendOobCode') {
        check(
          body['requestType'] == 'VERIFY_EMAIL' ||
              body['requestType'] == 'PASSWORD_RESET',
          'Unsupported message type',
        );
        return http.Response('{}', 200);
      }
    } else if (url.host == 'securetoken.googleapis.com') {
      refreshes++;
      check(
        request.body == 'grant_type=refresh_token&refresh_token=refresh',
        'Wrong refresh request',
      );
      return http.Response(
        jsonEncode({
          'user_id': 'abc123',
          'id_token': 'verified',
          'refresh_token': 'refresh',
          'expires_in': '3600',
        }),
        200,
      );
    } else if (url.host == 'project.firebaseio.com') {
      dataRequests++;
      check(
        url.path == '/skinBuddyPrivateV1/abc123/snapshot.json' &&
            url.queryParameters['auth'] == 'verified',
        'Wrong private target or authentication',
      );
      if (request.method == 'GET') {
        check(
          request.headers['x-firebase-etag'] == 'true',
          'Missing ETag request',
        );
        return http.Response.bytes(
          utf8.encode(data),
          200,
          headers: {'etag': tag},
        );
      }
      if (request.method == 'PUT') {
        if (request.headers['if-match'] != tag) {
          return http.Response.bytes(
            utf8.encode(data),
            412,
            headers: {'etag': tag},
          );
        }
        data = utf8.decode(request.bodyBytes);
        tag = '"next"';
        return http.Response.bytes(
          utf8.encode(data),
          200,
          headers: {'etag': tag},
        );
      }
    } else if (url.host == 'firebasestorage.googleapis.com') {
      check(
        request.headers['authorization'] == 'Firebase verified',
        'Missing private photo authentication',
      );
      final object = 'skinBuddyPrivateV1/abc123/$name';
      if (request.method == 'POST') {
        check(
          url.path == '/v0/b/private-bucket/o' &&
              url.queryParameters['name'] == object &&
              request.headers['x-goog-upload-protocol'] == 'multipart' &&
              request.bodyBytes.contains(255),
          'Malformed photo upload',
        );
        return http.Response('{}', 200);
      }
      if (request.method == 'GET') {
        check(
          url.pathSegments.last == object &&
              url.queryParameters['alt'] == 'media',
          'Public or unescaped photo path',
        );
        return http.Response.bytes(jpg, 200);
      }
    }
    throw StateError(
      'Unexpected request: ${request.method} ${url.host}${url.path}',
    );
  });
  final api = CloudApi(
    'test-key',
    'https://project.firebaseio.com',
    'private-bucket',
    client: client,
  );
  try {
    final session = await api.login(
      'test@example.com',
      'synthetic-password',
      create: true,
    );
    check(!session.verified, 'User should start unverified');
    await expectCode('UNVERIFIED', () => api.fetch(session));
    check(dataRequests == 0, 'Unverified user contacted private database');
    await api.sendVerification(session);
    await api.resetPassword('test@example.com');
    emailVerified = true;
    check(await api.verify(session), 'Email check did not unlock cloud access');
    check(
      refreshes == 1 && accountRequests == 5,
      'Missing token refresh or email request',
    );
    final initial = await api.fetch(session);
    check(initial.data == null, 'First read should be empty');
    const content = '{"test":"中文照護紀錄"}';
    final saved = await api.publish(session, content, initial.tag);
    check(
      saved.data == content && (await api.fetch(session)).data == content,
      'Records did not round trip',
    );
    await expectCode('CONFLICT', () => api.publish(session, '{}', initial.tag));
    check(
      (await api.fetch(session)).data == content,
      'Stale sync overwrote the cloud',
    );
    await api.uploadPhoto(session, name, jpg);
    check(
      (await api.downloadPhoto(session, name)).join(',') == jpg.join(','),
      'Private photo bytes changed',
    );
    stdout.writeln(
      'Cloud checks passed: verification gate, token refresh, private record round trip, write conflict, authenticated photo transport.',
    );
  } finally {
    api.close();
  }
}
