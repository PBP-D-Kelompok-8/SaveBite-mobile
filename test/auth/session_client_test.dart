import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SaveBiteSessionClient (Global Token Auth)', () {
    test(
      'login persists token, user_id, and username and restores on restart',
      () async {
        final mockHttp = MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/v1/auth/token/');
          expect(request.headers['Authorization'], isNull);

          final payload = jsonDecode(request.body) as Map<String, dynamic>;
          expect(payload, {'username': 'alice', 'password': 'secret123'});

          return http.Response(
            jsonEncode({
              'token': 'signed-token-123',
              'user_id': 42,
              'username': 'alice',
            }),
            200,
          );
        });

        final client = SaveBiteSessionClient(
          baseUrl: 'https://example.test',
          httpClient: mockHttp,
        );

        await client.login(username: ' alice ', password: 'secret123');
        expect(client.isAuthenticated, isTrue);
        expect(client.token, 'signed-token-123');
        expect(client.currentUserId, 42);
        expect(client.currentUsername, 'alice');

        // Simulate fresh app launch
        final restored = SaveBiteSessionClient(
          baseUrl: 'https://example.test',
          httpClient: MockClient((_) async => http.Response('', 200)),
        );
        await restored.restoreSession();

        expect(restored.hasRestored, isTrue);
        expect(restored.isAuthenticated, isTrue);
        expect(restored.token, 'signed-token-123');
        expect(restored.currentUserId, 42);
        expect(restored.currentUsername, 'alice');

        // Logout removes persisted session
        await restored.logout();
        expect(restored.isAuthenticated, isFalse);

        final afterLogout = SaveBiteSessionClient(
          baseUrl: 'https://example.test',
          httpClient: MockClient((_) async => http.Response('', 200)),
        );
        await afterLogout.restoreSession();
        expect(afterLogout.isAuthenticated, isFalse);
        expect(afterLogout.token, isNull);
      },
    );

    test(
      'register creates account, auto-logs in, and parses field errors',
      () async {
        var shouldFail = true;
        final mockHttp = MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/v1/auth/register/');

          if (shouldFail) {
            return http.Response(
              jsonEncode({
                'username': ['Username sudah digunakan.'],
              }),
              400,
            );
          }

          return http.Response(
            jsonEncode({
              'token': 'new-user-token',
              'user_id': 99,
              'username': 'charlie',
            }),
            201,
          );
        });

        final client = SaveBiteSessionClient(
          baseUrl: 'https://example.test',
          httpClient: mockHttp,
        );

        await expectLater(
          () => client.register(
            username: 'alice',
            password: 'StrongPassword123!',
            passwordConfirm: 'StrongPassword123!',
          ),
          throwsA(
            isA<SaveBiteAuthException>()
                .having(
                  (e) => e.firstErrorFor('username'),
                  'username error',
                  'Username sudah digunakan.',
                )
                .having((e) => e.statusCode, 'statusCode', 400),
          ),
        );
        expect(client.isAuthenticated, isFalse);

        shouldFail = false;
        await client.register(
          username: 'charlie',
          password: 'StrongPassword123!',
          passwordConfirm: 'StrongPassword123!',
        );
        expect(client.isAuthenticated, isTrue);
        expect(client.token, 'new-user-token');
        expect(client.currentUserId, 99);
        expect(client.currentUsername, 'charlie');
      },
    );

    test(
      'send attaches Authorization Token header and auto-clears on 401',
      () async {
        late http.Request captured;
        var return401 = false;

        final client = SaveBiteSessionClient(
          baseUrl: 'https://example.test',
          httpClient: MockClient((request) async {
            captured = request;
            if (return401) {
              return http.Response(
                jsonEncode({'detail': 'Invalid or expired token.'}),
                401,
              );
            }
            return http.Response(
              jsonEncode({'user_id': 11, 'username': 'budi'}),
              200,
            );
          }),
        );

        client.setSession(token: 'live-token', persist: true);
        await client.fetchMe();

        expect(captured.url.path, '/api/v1/auth/me/');
        expect(captured.headers['Authorization'], 'Token live-token');
        expect(client.currentUserId, 11);
        expect(client.currentUsername, 'budi');

        return401 = true;
        final res = await client.send(
          method: 'GET',
          uri: Uri.parse('https://example.test/api/v1/food-logs/'),
        );
        expect(res.statusCode, 401);
        expect(client.isAuthenticated, isFalse);
        expect(client.token, isNull);
      },
    );

    test(
      'login throws SaveBiteAuthException with detail message on 400 error',
      () async {
        final client = SaveBiteSessionClient(
          baseUrl: 'https://example.test',
          httpClient: MockClient((_) async {
            return http.Response(
              jsonEncode({'detail': 'Kredensial tidak valid.'}),
              400,
            );
          }),
        );

        await expectLater(
          () => client.login(username: 'alice', password: 'wrong'),
          throwsA(
            isA<SaveBiteAuthException>()
                .having((e) => e.message, 'message', 'Kredensial tidak valid.')
                .having((e) => e.statusCode, 'statusCode', 400),
          ),
        );
        expect(client.isAuthenticated, isFalse);
        expect(client.token, isNull);
      },
    );
  });
}
