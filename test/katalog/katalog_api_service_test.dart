import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/katalog/services/katalog_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const baseUrl = 'https://example.test';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  SaveBiteSessionClient createSessionClient(
    MockClient httpClient, {
    bool authenticated = false,
  }) {
    final sessionClient = SaveBiteSessionClient(
      baseUrl: baseUrl,
      httpClient: httpClient,
    );
    if (authenticated) {
      sessionClient.setSession(token: 'tok-123', userId: 7, username: 'ilham');
    }
    return sessionClient;
  }

  group('KatalogApiService public recipe endpoints', () {
    test('searchRecipes skips Authorization header even when logged in and parses list on 200', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/katalog/recipes/');
        expect(request.url.queryParameters['q'], 'chicken');
        expect(request.url.queryParameters['ingredients'], 'ayam, telur');
        expect(request.headers['Authorization'], isNull);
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
        sessionClient: createSessionClient(client, authenticated: true),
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
          sessionClient: createSessionClient(client),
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
        sessionClient: createSessionClient(client),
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
        sessionClient: createSessionClient(client),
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

    test('getRecipeDetail sends Token Authorization header when logged in and handles 404', () async {
      final client = MockClient((request) async {
        expect(request.headers['Authorization'], 'Token tok-xyz');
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

      final sessionClient = createSessionClient(client)
        ..setSession(token: 'tok-xyz', userId: 7, username: 'ilham');
      final service = KatalogApiService(sessionClient: sessionClient);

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
    });

    test(
      'getRecipeDetail clears expired token on 401 and retries once as guest',
      () async {
        var callCount = 0;
        final client = MockClient((request) async {
          callCount += 1;
          if (callCount == 1) {
            expect(request.headers['Authorization'], 'Token expired-tok');
            return http.Response(
              jsonEncode({'detail': 'Invalid or expired token.'}),
              401,
            );
          }
          expect(request.headers['Authorization'], isNull);
          return http.Response(
            jsonEncode({
              'meal_id': '52772',
              'name': 'Teriyaki Chicken Casserole',
              'thumbnail': '',
              'category': 'Chicken',
              'area': 'Japanese',
              'instructions': 'Cook well.',
              'tags': const [],
              'youtube': '',
              'source': '',
              'ingredients': const [],
              'is_saved': false,
              'bookmark_id': null,
            }),
            200,
          );
        });

        final sessionClient = createSessionClient(client)
          ..setSession(token: 'expired-tok', userId: 7, username: 'ilham');
        final service = KatalogApiService(sessionClient: sessionClient);

        final detail = await service.getRecipeDetail('52772');
        expect(callCount, 2);
        expect(sessionClient.isAuthenticated, isFalse);
        expect(detail.mealId, '52772');
        expect(detail.isSaved, isFalse);
      },
    );
  });

  group('KatalogApiService bookmark endpoints', () {
    test(
      'getBookmarks sends Token Authorization and clears session on 401',
      () async {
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
          expect(request.headers['Authorization'], 'Token tok-123');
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

        final sessionClient = createSessionClient(client, authenticated: true);
        final service = KatalogApiService(sessionClient: sessionClient);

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
        expect(sessionClient.isAuthenticated, isFalse);
      },
    );

    test(
      'saveBookmark sends Token Authorization and handles 201 and 200',
      () async {
        var statusCode = 201;

        final client = MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/v1/katalog/bookmarks/');
          expect(request.headers['Authorization'], 'Token tok-123');
          expect(request.headers['Content-Type'], contains('application/json'));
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
          sessionClient: createSessionClient(client, authenticated: true),
        );

        final created = await service.saveBookmark('52772');
        expect(created.id, 5);

        statusCode = 200;
        final existing = await service.saveBookmark('52772');
        expect(existing.id, 5);
      },
    );

    test('updateBookmarkNote sends PATCH with Token Authorization and note payload', () async {
      final client = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, '/api/v1/katalog/bookmarks/5/');
        expect(request.headers['Authorization'], 'Token tok-123');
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
        sessionClient: createSessionClient(client, authenticated: true),
      );

      final updated = await service.updateBookmarkNote(
        bookmarkId: 5,
        note: 'Pakai bawang putih lebih banyak',
      );
      expect(updated.note, 'Pakai bawang putih lebih banyak');
    });

    test('deleteBookmark sends DELETE with Token Authorization and handles 204 empty body', () async {
      final client = MockClient((request) async {
        expect(request.method, 'DELETE');
        expect(request.url.path, '/api/v1/katalog/bookmarks/5/');
        expect(request.headers['Authorization'], 'Token tok-123');
        return http.Response('', 204);
      });

      final service = KatalogApiService(
        sessionClient: createSessionClient(client, authenticated: true),
      );

      await service.deleteBookmark(5);
    });
  });
}
