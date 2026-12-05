import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:savebite_mobile/katalog/services/katalog_api_service.dart';
import 'package:savebite_mobile/katalog/services/katalog_session.dart';

void main() {
  const baseUrl = 'https://example.test';

  group('KatalogApiService.login', () {
    test('stores token and username on 200', () async {
      final session = KatalogSession();
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/auth/token/');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['username'], 'ilham');
        expect(body['password'], 'rahasia');
        return http.Response(jsonEncode({'token': 'abc.token.123'}), 200);
      });

      final service = KatalogApiService(
        baseUrl: baseUrl,
        client: client,
        session: session,
      );

      final token = await service.login(username: 'ilham', password: 'rahasia');
      expect(token, 'abc.token.123');
      expect(session.isLoggedIn, isTrue);
      expect(session.username, 'ilham');
    });

    test('throws KatalogApiException with detail message on 400', () async {
      final session = KatalogSession();
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'detail': 'Username atau password salah.'}),
          400,
        );
      });

      final service = KatalogApiService(
        baseUrl: baseUrl,
        client: client,
        session: session,
      );

      await expectLater(
        () => service.login(username: 'ilham', password: 'salah'),
        throwsA(
          isA<KatalogApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having(
                (e) => e.message,
                'message',
                'Username atau password salah.',
              ),
        ),
      );
      expect(session.isLoggedIn, isFalse);
    });
  });

  group('KatalogApiService public recipe endpoints', () {
    test('searchRecipes returns parsed list on 200', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/katalog/recipes/');
        expect(request.url.queryParameters['q'], 'chicken');
        expect(request.url.queryParameters['ingredients'], 'ayam, telur');
        return http.Response(
          jsonEncode([
            {
              'meal_id': '52772',
              'name': 'Teriyaki Chicken Casserole',
              'thumbnail': 'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
              'category': 'Chicken',
              'area': 'Japanese',
              'matches': 2,
            },
          ]),
          200,
        );
      });

      final service = KatalogApiService(
        baseUrl: baseUrl,
        client: client,
        session: KatalogSession(),
      );

      final recipes = await service.searchRecipes(
        query: 'chicken',
        ingredients: 'ayam, telur',
      );
      expect(recipes.length, 1);
      expect(recipes.first.mealId, '52772');
      expect(recipes.first.matches, 2);
    });

    test(
      'searchRecipes decodes UTF-8 characters when charset header is omitted',
      () async {
        final client = MockClient((request) async {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode([
                {
                  'meal_id': '52893',
                  'name': 'Crème Brûlée',
                  'thumbnail': '',
                  'category': 'Dessert',
                  'area': 'French',
                },
              ]),
            ),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final service = KatalogApiService(
          baseUrl: baseUrl,
          client: client,
          session: KatalogSession(),
        );

        final recipes = await service.searchRecipes(query: 'creme');
        expect(recipes.length, 1);
        expect(recipes.first.name, 'Crème Brûlée');
      },
    );

    test('searchRecipes throws field validation message on 400', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'ingredients': ['Masukkan maksimal 3 bahan sekaligus.'],
          }),
          400,
        );
      });

      final service = KatalogApiService(
        baseUrl: baseUrl,
        client: client,
        session: KatalogSession(),
      );

      await expectLater(
        () => service.searchRecipes(ingredients: 'a,b,c,d'),
        throwsA(
          isA<KatalogApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having(
                (e) => e.message,
                'message',
                'Masukkan maksimal 3 bahan sekaligus.',
              ),
        ),
      );
    });

    test('searchRecipes throws KatalogApiException on 503', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'detail': 'TheMealDB sedang tidak bisa dihubungi. Coba lagi nanti.',
          }),
          503,
        );
      });

      final service = KatalogApiService(
        baseUrl: baseUrl,
        client: client,
        session: KatalogSession(),
      );

      await expectLater(
        () => service.searchRecipes(query: 'pasta'),
        throwsA(
          isA<KatalogApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            503,
          ),
        ),
      );
    });

    test(
      'getRecipeDetail sends token header when logged in and handles 404',
      () async {
        final session = KatalogSession()
          ..setSession(token: 'token-xyz', username: 'ilham');

        final client = MockClient((request) async {
          expect(request.headers['Authorization'], 'Token token-xyz');
          if (request.url.path.endsWith('/52772/')) {
            return http.Response(
              jsonEncode({
                'meal_id': '52772',
                'name': 'Teriyaki Chicken Casserole',
                'thumbnail': '',
                'category': 'Chicken',
                'area': 'Japanese',
                'instructions': 'Cook well.',
                'tags': ['Meat'],
                'youtube': '',
                'source': '',
                'ingredients': [
                  {'name': 'Chicken', 'measure': '250g'},
                ],
                'is_saved': true,
                'bookmark_id': 9,
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({'detail': 'Resep tidak ditemukan.'}),
            404,
          );
        });

        final service = KatalogApiService(
          baseUrl: baseUrl,
          client: client,
          session: session,
        );

        final detail = await service.getRecipeDetail('52772');
        expect(detail.isSaved, isTrue);
        expect(detail.bookmarkId, 9);

        await expectLater(
          () => service.getRecipeDetail('99999'),
          throwsA(
            isA<KatalogApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              404,
            ),
          ),
        );
      },
    );
  });

  group('KatalogApiService bookmark endpoints', () {
    test('getBookmarks parses list on 200 and clears session on 401', () async {
      final session = KatalogSession()
        ..setSession(token: 'valid-token', username: 'ilham');

      var returnUnauthorized = false;
      final client = MockClient((request) async {
        if (returnUnauthorized) {
          return http.Response(
            jsonEncode({
              'detail': 'Authentication credentials were not provided.',
            }),
            401,
          );
        }
        expect(request.headers['Authorization'], 'Token valid-token');
        return http.Response(
          jsonEncode([
            {
              'id': 3,
              'meal_id': '52772',
              'name': 'Teriyaki Chicken Casserole',
              'thumbnail': '',
              'category': 'Chicken',
              'area': 'Japanese',
              'note': 'Catatan awal',
              'created_at': '2026-11-30T08:00:00Z',
              'updated_at': '2026-11-30T08:00:00Z',
            },
          ]),
          200,
        );
      });

      final service = KatalogApiService(
        baseUrl: baseUrl,
        client: client,
        session: session,
      );

      final list = await service.getBookmarks();
      expect(list.length, 1);
      expect(list.first.note, 'Catatan awal');

      returnUnauthorized = true;
      await expectLater(
        () => service.getBookmarks(),
        throwsA(
          isA<KatalogApiException>().having(
            (e) => e.isUnauthorized,
            'isUnauthorized',
            isTrue,
          ),
        ),
      );
      expect(session.isLoggedIn, isFalse);
    });

    test('saveBookmark handles both 201 created and 200 existing', () async {
      final session = KatalogSession()
        ..setSession(token: 'token-123', username: 'ilham');
      var statusCode = 201;

      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/katalog/bookmarks/');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['meal_id'], '52772');
        return http.Response(
          jsonEncode({
            'id': 5,
            'meal_id': '52772',
            'name': 'Teriyaki Chicken Casserole',
            'thumbnail': '',
            'category': 'Chicken',
            'area': 'Japanese',
            'note': '',
            'created_at': '2026-11-30T08:00:00Z',
            'updated_at': '2026-11-30T08:00:00Z',
          }),
          statusCode,
        );
      });

      final service = KatalogApiService(
        baseUrl: baseUrl,
        client: client,
        session: session,
      );

      final created = await service.saveBookmark('52772');
      expect(created.id, 5);

      statusCode = 200;
      final existing = await service.saveBookmark('52772');
      expect(existing.id, 5);
    });

    test('updateBookmarkNote sends PATCH with note payload', () async {
      final session = KatalogSession()
        ..setSession(token: 'token-123', username: 'ilham');

      final client = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, '/api/v1/katalog/bookmarks/5/');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['note'], 'Pakai bawang putih lebih banyak');
        return http.Response(
          jsonEncode({
            'id': 5,
            'meal_id': '52772',
            'name': 'Teriyaki Chicken Casserole',
            'thumbnail': '',
            'category': 'Chicken',
            'area': 'Japanese',
            'note': 'Pakai bawang putih lebih banyak',
            'created_at': '2026-11-30T08:00:00Z',
            'updated_at': '2026-11-30T09:00:00Z',
          }),
          200,
        );
      });

      final service = KatalogApiService(
        baseUrl: baseUrl,
        client: client,
        session: session,
      );

      final updated = await service.updateBookmarkNote(
        bookmarkId: 5,
        note: 'Pakai bawang putih lebih banyak',
      );
      expect(updated.note, 'Pakai bawang putih lebih banyak');
    });

    test(
      'deleteBookmark handles 204 empty body without JSON decode error',
      () async {
        final session = KatalogSession()
          ..setSession(token: 'token-123', username: 'ilham');

        final client = MockClient((request) async {
          expect(request.method, 'DELETE');
          expect(request.url.path, '/api/v1/katalog/bookmarks/5/');
          return http.Response('', 204);
        });

        final service = KatalogApiService(
          baseUrl: baseUrl,
          client: client,
          session: session,
        );

        await service.deleteBookmark(5);
      },
    );
  });
}
