import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/katalog/screens/katalog_page.dart';
import 'package:savebite_mobile/katalog/screens/recipe_detail_page.dart';
import 'package:savebite_mobile/katalog/screens/saved_recipes_page.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const baseUrl = 'https://example.test';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrapWithApp(
    Widget home, {
    required SaveBiteSessionClient sessionClient,
  }) {
    return ChangeNotifierProvider<SaveBiteSessionClient>.value(
      value: sessionClient,
      child: MaterialApp(theme: SaveBiteTheme.build(), home: home),
    );
  }

  SaveBiteSessionClient createSessionClient(
    MockClient client, {
    bool authenticated = false,
    String username = 'ilham',
  }) {
    final sessionClient = SaveBiteSessionClient(
      baseUrl: baseUrl,
      httpClient: client,
    );
    if (authenticated) {
      sessionClient.setSession(token: 'tok-123', userId: 7, username: username);
    }
    return sessionClient;
  }

  group('KatalogPage widget tests', () {
    testWidgets(
      'validates max 3 ingredients, renders search results, and omits AppBar auth button',
      (WidgetTester tester) async {
        var requestCount = 0;
        final client = MockClient((request) async {
          requestCount += 1;
          return http.Response(
            jsonEncode([
              {
                'meal_id': '52772',
                'name': 'Chicken Alfredo',
                'thumbnail': '',
                'category': 'Pasta',
                'area': 'Italian',
                'matches': 2,
              },
            ]),
            200,
          );
        });

        final sessionClient = createSessionClient(client, authenticated: true);

        await tester.pumpWidget(
          wrapWithApp(const KatalogPage(), sessionClient: sessionClient),
        );

        expect(find.byIcon(Icons.bookmarks_outlined), findsOneWidget);
        expect(find.byIcon(Icons.logout_rounded), findsNothing);
        expect(find.byIcon(Icons.login_rounded), findsNothing);
        expect(find.text('Masuk sebagai ilham'), findsNothing);

        await tester.tap(find.widgetWithText(FilledButton, 'Cari resep'));
        await tester.pump();
        expect(find.text('Siap mengolah bahan sisa?'), findsOneWidget);
        expect(requestCount, 0);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Bahan sisa'),
          'ayam, nasi, telur, keju',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Cari resep'));
        await tester.pump();

        expect(
          find.text('Masukkan maksimal 3 bahan sekaligus.'),
          findsOneWidget,
        );
        expect(requestCount, 0);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Bahan sisa'),
          'ayam, nasi',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Cari resep'));
        await tester.pumpAndSettle();

        expect(requestCount, 1);
        expect(find.text('Chicken Alfredo'), findsOneWidget);
        expect(find.text('Cocok dengan 2 bahan'), findsOneWidget);
      },
    );

    testWidgets(
      'opens global LoginPage on Simpan when logged out then saves bookmark',
      (WidgetTester tester) async {
        var bookmarkSaved = false;
        final client = MockClient((request) async {
          if (request.url.path == '/api/v1/katalog/recipes/') {
            return http.Response(
              jsonEncode([
                {
                  'meal_id': '52772',
                  'name': 'Chicken Alfredo',
                  'thumbnail': '',
                  'category': 'Pasta',
                  'area': 'Italian',
                },
              ]),
              200,
            );
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/auth/token/') {
            return http.Response(
              jsonEncode({
                'token': 'tok-login-1',
                'user_id': 7,
                'username': 'ilham',
              }),
              200,
            );
          }
          if (request.url.path == '/api/v1/katalog/bookmarks/' &&
              request.method == 'POST') {
            expect(request.headers['Authorization'], 'Token tok-login-1');
            bookmarkSaved = true;
            return http.Response(
              jsonEncode({
                'id': 1,
                'meal_id': '52772',
                'name': 'Chicken Alfredo',
                'thumbnail': '',
                'category': 'Pasta',
                'area': 'Italian',
                'note': '',
              }),
              201,
            );
          }
          return http.Response('{}', 404);
        });

        final sessionClient = createSessionClient(client);

        await tester.pumpWidget(
          wrapWithApp(const KatalogPage(), sessionClient: sessionClient),
        );

        await tester.tap(find.widgetWithText(ActionChip, 'Pasta'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.widgetWithText(OutlinedButton, 'Simpan'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(OutlinedButton, 'Simpan'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('login_username_field')), findsOneWidget);
        expect(find.byKey(const Key('login_password_field')), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('login_username_field')),
          'ilham',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'pass123',
        );
        await tester.ensureVisible(
          find.byKey(const Key('login_submit_button')),
        );
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();

        expect(bookmarkSaved, isTrue);
        expect(sessionClient.isAuthenticated, isTrue);
        expect(
          find.text('Resep "Chicken Alfredo" disimpan ke daftar.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'shares authenticated state from Provider SaveBiteSessionClient via LeftDrawer',
      (WidgetTester tester) async {
        final sessionClient = createSessionClient(
          MockClient((_) async => http.Response('{}', 200)),
          authenticated: true,
          username: 'geo',
        );

        await tester.pumpWidget(
          wrapWithApp(const KatalogPage(), sessionClient: sessionClient),
        );

        await tester.tap(find.byTooltip('Open navigation menu'));
        await tester.pumpAndSettle();

        expect(find.text('Halo, geo'), findsOneWidget);
        expect(find.byKey(const Key('drawer_logout_tile')), findsOneWidget);

        await tester.ensureVisible(find.byKey(const Key('drawer_logout_tile')));
        await tester.tap(find.byKey(const Key('drawer_logout_tile')));
        await tester.pumpAndSettle();

        expect(sessionClient.isAuthenticated, isFalse);

        await tester.tap(find.byTooltip('Open navigation menu'));
        await tester.pumpAndSettle();

        expect(find.text('Mode Tamu'), findsOneWidget);
        expect(find.byKey(const Key('drawer_login_tile')), findsOneWidget);
      },
    );
  });

  group('RecipeDetailPage widget tests', () {
    testWidgets('renders ingredients and instructions and saves bookmark', (
      WidgetTester tester,
    ) async {
      final client = MockClient((request) async {
        if (request.url.path == '/api/v1/katalog/recipes/52772/') {
          return http.Response(
            jsonEncode({
              'meal_id': '52772',
              'name': 'Chicken Alfredo',
              'thumbnail': '',
              'category': 'Pasta',
              'area': 'Italian',
              'instructions': 'Rebus pasta lalu campur saus.',
              'tags': ['Pasta'],
              'youtube': '',
              'source': 'https://example.com',
              'ingredients': [
                {'name': 'Pasta', 'measure': '200 g'},
                {'name': 'Dada ayam', 'measure': '250 g'},
              ],
              'is_saved': false,
              'bookmark_id': null,
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/katalog/bookmarks/' &&
            request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'id': 11,
              'meal_id': '52772',
              'name': 'Chicken Alfredo',
              'thumbnail': '',
              'category': 'Pasta',
              'area': 'Italian',
              'note': '',
            }),
            201,
          );
        }
        return http.Response('{}', 404);
      });

      final sessionClient = createSessionClient(client, authenticated: true);

      await tester.pumpWidget(
        wrapWithApp(
          const RecipeDetailPage(mealId: '52772'),
          sessionClient: sessionClient,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bahan'), findsOneWidget);
      expect(find.text('Pasta'), findsWidgets);
      expect(find.text('200 g'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Cara memasak'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Cara memasak'), findsOneWidget);
      expect(find.text('Rebus pasta lalu campur saus.'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Simpan resep'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan resep'));
      await tester.pumpAndSettle();

      expect(find.text('Tersimpan'), findsOneWidget);
      expect(find.text('Hapus dari daftar'), findsOneWidget);
    });
  });

  group('SavedRecipesPage and EditNotePage widget tests', () {
    testWidgets('edits note and deletes bookmark', (WidgetTester tester) async {
      var deleted = false;
      final client = MockClient((request) async {
        if (request.url.path == '/api/v1/katalog/bookmarks/' &&
            request.method == 'GET') {
          return http.Response(
            jsonEncode([
              {
                'id': 5,
                'meal_id': '52772',
                'name': 'Chicken Alfredo',
                'thumbnail': '',
                'category': 'Pasta',
                'area': 'Italian',
                'note': 'Catatan lama',
              },
            ]),
            200,
          );
        }
        if (request.url.path == '/api/v1/katalog/bookmarks/5/' &&
            request.method == 'PATCH') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'id': 5,
              'meal_id': '52772',
              'name': 'Chicken Alfredo',
              'thumbnail': '',
              'category': 'Pasta',
              'area': 'Italian',
              'note': body['note'],
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/katalog/bookmarks/5/' &&
            request.method == 'DELETE') {
          deleted = true;
          return http.Response('', 204);
        }
        return http.Response('{}', 404);
      });

      final sessionClient = createSessionClient(client, authenticated: true);

      await tester.pumpWidget(
        wrapWithApp(const SavedRecipesPage(), sessionClient: sessionClient),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 resep tersimpan'), findsOneWidget);
      expect(find.text('Catatan lama'), findsOneWidget);

      await tester.ensureVisible(find.text('Edit catatan'));
      await tester.tap(find.text('Edit catatan'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Catatan Resep'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField),
        'Pakai susu rendah lemak.',
      );
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();

      expect(find.text('Pakai susu rendah lemak.'), findsOneWidget);

      await tester.ensureVisible(find.text('Hapus dari daftar'));
      await tester.tap(find.text('Hapus dari daftar'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(deleted, isTrue);
      expect(find.text('0 resep tersimpan'), findsOneWidget);
      expect(find.text('Belum ada resep tersimpan.'), findsOneWidget);
    });

    testWidgets(
      'opens global LoginPage when logged out, loads once after login, and clears on logout',
      (WidgetTester tester) async {
        var bookmarkGetCount = 0;
        final client = MockClient((request) async {
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/auth/token/') {
            return http.Response(
              jsonEncode({
                'token': 'tok-saved-1',
                'user_id': 7,
                'username': 'ilham',
              }),
              200,
            );
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/katalog/bookmarks/') {
            bookmarkGetCount += 1;
            return http.Response(jsonEncode([]), 200);
          }
          return http.Response('{}', 404);
        });

        final sessionClient = createSessionClient(client);

        await tester.pumpWidget(
          wrapWithApp(const SavedRecipesPage(), sessionClient: sessionClient),
        );

        expect(find.text('Login diperlukan'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('login_username_field')), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('login_username_field')),
          'ilham',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'pass123',
        );
        await tester.ensureVisible(
          find.byKey(const Key('login_submit_button')),
        );
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();

        expect(bookmarkGetCount, 1);
        expect(find.text('0 resep tersimpan'), findsOneWidget);
        expect(find.text('Belum ada resep tersimpan.'), findsOneWidget);

        await sessionClient.logout();
        await tester.pump();

        expect(find.text('Login diperlukan'), findsOneWidget);
      },
    );

    testWidgets(
      'clears previous user bookmarks before re-login as a different user',
      (WidgetTester tester) async {
        var currentUser = 'userA';
        var bookmarkGetCount = 0;
        final client = MockClient((request) async {
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/auth/token/') {
            currentUser = 'userB';
            return http.Response(
              jsonEncode({
                'token': 'tok-user-b',
                'user_id': 9,
                'username': 'userB',
              }),
              200,
            );
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/katalog/bookmarks/') {
            bookmarkGetCount += 1;
            if (currentUser == 'userA') {
              return http.Response(
                jsonEncode([
                  {
                    'id': 5,
                    'meal_id': '52772',
                    'name': 'Chicken Alfredo',
                    'thumbnail': '',
                    'category': 'Pasta',
                    'area': 'Italian',
                    'note': 'Milik User A',
                  },
                ]),
                200,
              );
            }
            return http.Response(jsonEncode([]), 200);
          }
          return http.Response('{}', 404);
        });

        final sessionClient = createSessionClient(
          client,
          authenticated: true,
          username: 'userA',
        );

        await tester.pumpWidget(
          wrapWithApp(const SavedRecipesPage(), sessionClient: sessionClient),
        );
        await tester.pumpAndSettle();

        expect(find.text('Chicken Alfredo'), findsOneWidget);
        expect(bookmarkGetCount, 1);

        await sessionClient.logout();
        await tester.pump();
        expect(find.text('Login diperlukan'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('login_username_field')),
          'userB',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'pass123',
        );
        await tester.ensureVisible(
          find.byKey(const Key('login_submit_button')),
        );
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();

        expect(bookmarkGetCount, 2);
        expect(find.text('Chicken Alfredo'), findsNothing);
        expect(find.text('0 resep tersimpan'), findsOneWidget);
        expect(find.text('Belum ada resep tersimpan.'), findsOneWidget);
      },
    );

    testWidgets(
      'handles 401 in EditNotePage then re-logins and updates note without duplicate GET',
      (WidgetTester tester) async {
        var bookmarkGetCount = 0;
        var patchCount = 0;
        final client = MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/katalog/bookmarks/') {
            bookmarkGetCount += 1;
            return http.Response(
              jsonEncode([
                {
                  'id': 5,
                  'meal_id': '52772',
                  'name': 'Chicken Alfredo',
                  'thumbnail': '',
                  'category': 'Pasta',
                  'area': 'Italian',
                  'note': 'Catatan lama',
                },
              ]),
              200,
            );
          }
          if (request.method == 'PATCH' &&
              request.url.path == '/api/v1/katalog/bookmarks/5/') {
            patchCount += 1;
            if (patchCount == 1) {
              return http.Response(
                jsonEncode({'detail': 'Invalid or expired token.'}),
                401,
              );
            }
            expect(request.headers['Authorization'], 'Token tok-relogin');
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'id': 5,
                'meal_id': '52772',
                'name': 'Chicken Alfredo',
                'thumbnail': '',
                'category': 'Pasta',
                'area': 'Italian',
                'note': body['note'],
              }),
              200,
            );
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/auth/token/') {
            return http.Response(
              jsonEncode({
                'token': 'tok-relogin',
                'user_id': 7,
                'username': 'ilham',
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        });

        final sessionClient = createSessionClient(client, authenticated: true);

        await tester.pumpWidget(
          wrapWithApp(const SavedRecipesPage(), sessionClient: sessionClient),
        );
        await tester.pumpAndSettle();

        expect(bookmarkGetCount, 1);

        await tester.ensureVisible(find.text('Edit catatan'));
        await tester.tap(find.text('Edit catatan'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField),
          'Catatan baru setelah login ulang.',
        );
        await tester.tap(find.text('Simpan perubahan'));
        await tester.pumpAndSettle();

        expect(
          find.text('Sesi login berakhir. Silakan masuk kembali.'),
          findsOneWidget,
        );
        expect(sessionClient.isAuthenticated, isFalse);

        await tester.tap(find.text('Simpan perubahan'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('login_username_field')), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('login_username_field')),
          'ilham',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'pass123',
        );
        await tester.ensureVisible(
          find.byKey(const Key('login_submit_button')),
        );
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();

        expect(patchCount, 2);
        expect(bookmarkGetCount, 1);
        expect(find.text('Catatan baru setelah login ulang.'), findsOneWidget);
      },
    );
  });
}
