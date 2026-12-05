import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:savebite_mobile/katalog/screens/katalog_page.dart';
import 'package:savebite_mobile/katalog/screens/recipe_detail_page.dart';
import 'package:savebite_mobile/katalog/screens/saved_recipes_page.dart';
import 'package:savebite_mobile/katalog/services/katalog_api_service.dart';
import 'package:savebite_mobile/katalog/services/katalog_session.dart';

void main() {
  const baseUrl = 'https://example.test';

  Widget wrapWithApp(Widget home) {
    return MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
        useMaterial3: true,
      ),
      home: home,
    );
  }

  group('KatalogPage widget tests', () {
    testWidgets('validates max 3 ingredients and renders search results', (
      WidgetTester tester,
    ) async {
      var requestCount = 0;
      final session = KatalogSession();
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

      final apiService = KatalogApiService(
        baseUrl: baseUrl,
        client: client,
        session: session,
      );

      await tester.pumpWidget(
        wrapWithApp(KatalogPage(apiService: apiService, session: session)),
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Bahan sisa'),
        'ayam, nasi, telur, keju',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Cari resep'));
      await tester.pump();

      expect(find.text('Masukkan maksimal 3 bahan sekaligus.'), findsOneWidget);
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
    });

    testWidgets('prompts login on Simpan when logged out then saves bookmark', (
      WidgetTester tester,
    ) async {
      var bookmarkSaved = false;
      final session = KatalogSession();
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
        if (request.url.path == '/api/v1/auth/token/') {
          return http.Response(jsonEncode({'token': 'token-123'}), 200);
        }
        if (request.url.path == '/api/v1/katalog/bookmarks/' &&
            request.method == 'POST') {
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

      final apiService = KatalogApiService(
        baseUrl: baseUrl,
        client: client,
        session: session,
      );

      await tester.pumpWidget(
        wrapWithApp(KatalogPage(apiService: apiService, session: session)),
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

      expect(find.text('Masuk ke SaveBite'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Username'),
        'ilham',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'pass123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();

      expect(bookmarkSaved, isTrue);
      expect(session.isLoggedIn, isTrue);
      expect(
        find.text('Resep "Chicken Alfredo" disimpan ke daftar.'),
        findsOneWidget,
      );
    });
  });

  group('RecipeDetailPage widget tests', () {
    testWidgets('renders ingredients and instructions and saves bookmark', (
      WidgetTester tester,
    ) async {
      final session = KatalogSession()
        ..setSession(token: 'token-123', username: 'ilham');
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

      final apiService = KatalogApiService(
        baseUrl: baseUrl,
        client: client,
        session: session,
      );

      await tester.pumpWidget(
        wrapWithApp(
          RecipeDetailPage(
            mealId: '52772',
            apiService: apiService,
            session: session,
          ),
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
      final session = KatalogSession()
        ..setSession(token: 'token-123', username: 'ilham');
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

      final apiService = KatalogApiService(
        baseUrl: baseUrl,
        client: client,
        session: session,
      );

      await tester.pumpWidget(
        wrapWithApp(SavedRecipesPage(apiService: apiService, session: session)),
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
  });
}
