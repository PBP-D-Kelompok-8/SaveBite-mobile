import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/auth/screens/login_page.dart';
import 'package:savebite_mobile/auth/screens/register_page.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/widgets/left_drawer.dart';
import 'package:savebite_mobile/widgets/savebite_chrome.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrapWithSession(SaveBiteSessionClient session, Widget child) {
    return ChangeNotifierProvider<SaveBiteSessionClient>.value(
      value: session,
      child: MaterialApp(home: child),
    );
  }

  group('LoginPage', () {
    testWidgets('shows validation error when fields are empty', (tester) async {
      final session = SaveBiteSessionClient(
        baseUrl: 'https://example.test',
        httpClient: MockClient((_) async => http.Response('', 200)),
      );

      await tester.pumpWidget(wrapWithSession(session, const LoginPage()));
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pump();

      expect(find.text('Username wajib diisi.'), findsOneWidget);
      expect(find.text('Password wajib diisi.'), findsOneWidget);
    });

    testWidgets('logs in successfully and pops with true', (tester) async {
      final session = SaveBiteSessionClient(
        baseUrl: 'https://example.test',
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/v1/auth/token/') {
            return http.Response(
              jsonEncode({
                'token': 'tok-123',
                'user_id': 5,
                'username': 'siti',
              }),
              200,
            );
          }
          return http.Response('', 404);
        }),
      );

      bool? result;
      await tester.pumpWidget(
        wrapWithSession(
          session,
          Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                  );
                },
                child: const Text('Buka Login'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Login'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('login_username_field')),
        'siti',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        'password123',
      );
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();

      expect(result, isTrue);
      expect(session.isAuthenticated, isTrue);
      expect(session.currentUsername, 'siti');
      expect(session.currentUserId, 5);
    });

    testWidgets('shows error banner on invalid credentials', (tester) async {
      final session = SaveBiteSessionClient(
        baseUrl: 'https://example.test',
        httpClient: MockClient((_) async {
          return http.Response(
            jsonEncode({'detail': 'Username atau password salah.'}),
            400,
          );
        }),
      );

      await tester.pumpWidget(wrapWithSession(session, const LoginPage()));
      await tester.enterText(
        find.byKey(const Key('login_username_field')),
        'siti',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        'wrong',
      );
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Username atau password salah.'), findsOneWidget);
      expect(session.isAuthenticated, isFalse);
    });
  });

  group('RegisterPage', () {
    testWidgets('registers user and auto-logs in', (tester) async {
      final session = SaveBiteSessionClient(
        baseUrl: 'https://example.test',
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/v1/auth/register/') {
            return http.Response(
              jsonEncode({
                'token': 'reg-tok',
                'user_id': 12,
                'username': 'dina',
              }),
              201,
            );
          }
          return http.Response('', 404);
        }),
      );

      await tester.pumpWidget(wrapWithSession(session, const RegisterPage()));
      await tester.enterText(
        find.byKey(const Key('register_username_field')),
        'dina',
      );
      await tester.enterText(
        find.byKey(const Key('register_password_field')),
        'StrongPass123!',
      );
      await tester.enterText(
        find.byKey(const Key('register_confirm_field')),
        'StrongPass123!',
      );
      await tester.ensureVisible(
        find.byKey(const Key('register_submit_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('register_submit_button')));
      await tester.pumpAndSettle();

      expect(session.isAuthenticated, isTrue);
      expect(session.currentUsername, 'dina');
      expect(session.currentUserId, 12);
    });

    testWidgets('shows per-field backend errors on 400 response', (
      tester,
    ) async {
      final session = SaveBiteSessionClient(
        baseUrl: 'https://example.test',
        httpClient: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'username': ['Username sudah digunakan.'],
            }),
            400,
          );
        }),
      );

      await tester.pumpWidget(wrapWithSession(session, const RegisterPage()));
      await tester.enterText(
        find.byKey(const Key('register_username_field')),
        'dina',
      );
      await tester.enterText(
        find.byKey(const Key('register_password_field')),
        'StrongPass123!',
      );
      await tester.enterText(
        find.byKey(const Key('register_confirm_field')),
        'StrongPass123!',
      );
      await tester.ensureVisible(
        find.byKey(const Key('register_submit_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('register_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Username sudah digunakan.'), findsOneWidget);
      expect(session.isAuthenticated, isFalse);
    });
  });

  group('LeftDrawer auth integration', () {
    testWidgets(
      'displays Mode Tamu & login tile when unauthenticated, then switches on login and logout',
      (tester) async {
        final session = SaveBiteSessionClient(
          baseUrl: 'https://example.test',
          httpClient: MockClient((_) async => http.Response('', 200)),
        );
        final scaffoldKey = GlobalKey<ScaffoldState>();

        await tester.pumpWidget(
          wrapWithSession(
            session,
            Scaffold(
              key: scaffoldKey,
              appBar: AppBar(title: const Text('Home')),
              drawer: const LeftDrawer(),
              body: const SizedBox.shrink(),
            ),
          ),
        );

        scaffoldKey.currentState!.openDrawer();
        await tester.pumpAndSettle();

        expect(find.text('Mode Tamu'), findsOneWidget);
        expect(find.byKey(const Key('drawer_login_tile')), findsOneWidget);
        expect(find.byKey(const Key('drawer_logout_tile')), findsNothing);

        session.setSession(token: 'abc', userId: 1, username: 'reshandy');
        await tester.pumpAndSettle();

        expect(find.text('Halo, reshandy'), findsOneWidget);
        expect(find.byKey(const Key('drawer_logout_tile')), findsOneWidget);
        expect(find.byKey(const Key('drawer_login_tile')), findsNothing);

        await tester.tap(find.byKey(const Key('drawer_logout_tile')));
        await tester.pumpAndSettle();

        expect(session.isAuthenticated, isFalse);

        scaffoldKey.currentState!.openDrawer();
        await tester.pumpAndSettle();

        expect(find.text('Mode Tamu'), findsOneWidget);
        expect(find.byKey(const Key('drawer_login_tile')), findsOneWidget);
      },
    );
  });

  group('SaveBiteNavbar dropdown auth integration', () {
    testWidgets(
      'expands dropdown showing module links and switches Login/Daftar to Keluar',
      (tester) async {
        final session = SaveBiteSessionClient(
          baseUrl: 'https://example.test',
          httpClient: MockClient((_) async => http.Response('', 200)),
        );

        await tester.pumpWidget(
          wrapWithSession(
            session,
            const Scaffold(
              body: Column(
                children: [
                  SaveBiteNavbar(activeRoute: 'home'),
                  Spacer(),
                ],
              ),
            ),
          ),
        );

        // Expand navbar dropdown
        await tester.tap(find.byKey(const Key('navbar_menu_toggle')));
        await tester.pumpAndSettle();

        expect(find.text('Planner'), findsOneWidget);
        expect(find.text('Resep'), findsOneWidget);
        expect(find.text('Komunitas'), findsOneWidget);
        expect(find.text('Request'), findsOneWidget);
        expect(find.text('Jurnal'), findsOneWidget);
        expect(find.byKey(const Key('navbar_login_button')), findsOneWidget);
        expect(find.byKey(const Key('navbar_register_button')), findsOneWidget);
        expect(find.byKey(const Key('navbar_logout_button')), findsNothing);

        // Simulate login
        session.setSession(token: 'tok', userId: 7, username: 'reshandy');
        await tester.pumpAndSettle();

        expect(find.text('Halo, reshandy'), findsOneWidget);
        expect(find.byKey(const Key('navbar_logout_button')), findsOneWidget);
        expect(find.byKey(const Key('navbar_login_button')), findsNothing);

        // Tap logout
        await tester.tap(find.byKey(const Key('navbar_logout_button')));
        await tester.pumpAndSettle();

        expect(session.isAuthenticated, isFalse);
      },
    );
  });
}
