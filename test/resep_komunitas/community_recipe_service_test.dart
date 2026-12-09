import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/resep_komunitas/models/community_recipe.dart';
import 'package:savebite_mobile/resep_komunitas/services/community_recipe_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> recipeJson({
  int id = 1,
  String title = 'Nasi Goreng Sisa',
}) {
  return {
    'id': id,
    'author': 'alice',
    'title': title,
    'main_ingred': 'Nasi',
    'image_url': '',
    'description': 'Nasi semalam diolah lagi.',
    'ingredients': 'Nasi\nTelur',
    'steps': '1. Tumis\n2. Sajikan',
    'last_edited': '2026-12-06T10:30:00+07:00',
  };
}

SaveBiteSessionClient buildSession(
  MockClient mock, {
  bool loggedIn = true,
  Duration timeout = const Duration(seconds: 15),
}) {
  final session = SaveBiteSessionClient(
    baseUrl: 'https://example.test',
    httpClient: mock,
    timeout: timeout,
  );
  if (loggedIn) session.setSession(token: 'tok-123', username: 'alice');
  return session;
}

const _draft = CommunityRecipe(
  title: 'Tumis Kangkung',
  mainIngred: 'Kangkung',
  description: 'Kangkung sisa dimasak lagi',
  ingredients: 'Kangkung\nBawang putih',
  steps: '1. Tumis bawang',
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('fetchRecipes', () {
    test('mem-parse array JSON DRF dan mengirim header token', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/recipes/');
        expect(request.url.queryParameters, isEmpty);
        expect(request.headers['Authorization'], 'Token tok-123');
        return http.Response(
          jsonEncode([
            recipeJson(),
            recipeJson(id: 2, title: 'Tumis Kangkung'),
          ]),
          200,
        );
      });
      final service = CommunityRecipeService(sessionClient: buildSession(mock));

      final recipes = await service.fetchRecipes();

      expect(recipes, hasLength(2));
      expect(recipes.first.id, 1);
      expect(recipes.last.title, 'Tumis Kangkung');
    });

    test('mengirim kata kunci pencarian sebagai query q', () async {
      final mock = MockClient((request) async {
        expect(request.url.queryParameters['q'], 'nasi goreng');
        return http.Response('[]', 200);
      });
      final service = CommunityRecipeService(sessionClient: buildSession(mock));

      final recipes = await service.fetchRecipes(query: '  nasi goreng ');

      expect(recipes, isEmpty);
    });

    test('mendukung respons terpaginasi (results)', () async {
      final mock = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'count': 1,
            'results': [recipeJson()],
          }),
          200,
        );
      });
      final service = CommunityRecipeService(sessionClient: buildSession(mock));

      expect(await service.fetchRecipes(), hasLength(1));
    });

    test('mengulang tanpa token saat token kedaluwarsa (401)', () async {
      final seen = <String?>[];
      final mock = MockClient((request) async {
        seen.add(request.headers['Authorization']);
        if (request.headers['Authorization'] != null) {
          return http.Response(
            jsonEncode({'detail': 'Invalid or expired token.'}),
            401,
          );
        }
        return http.Response(jsonEncode([recipeJson()]), 200);
      });
      final session = buildSession(mock);
      final service = CommunityRecipeService(sessionClient: session);

      final recipes = await service.fetchRecipes();

      expect(recipes, hasLength(1));
      expect(seen, ['Token tok-123', null]);
      expect(session.isAuthenticated, isFalse);
    });

    test('respons non-JSON menghasilkan pesan format tidak dikenali', () async {
      final mock = MockClient((request) async {
        return http.Response('<html>bukan json</html>', 200);
      });
      final service = CommunityRecipeService(sessionClient: buildSession(mock));

      await expectLater(
        service.fetchRecipes(),
        throwsA(
          isA<CommunityRecipeException>().having(
            (e) => e.message,
            'message',
            contains('tidak dikenali'),
          ),
        ),
      );
    });
  });

  group('fetchRecipe', () {
    test('memanggil GET /api/v1/recipes/<id>/', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/recipes/5/');
        return http.Response(jsonEncode(recipeJson(id: 5)), 200);
      });
      final service = CommunityRecipeService(sessionClient: buildSession(mock));

      final recipe = await service.fetchRecipe(5);

      expect(recipe.id, 5);
    });
  });

  group('createRecipe', () {
    test('mengirim POST JSON dengan header Authorization', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/recipes/');
        expect(request.headers['Authorization'], 'Token tok-123');
        expect(request.headers['Content-Type'], startsWith('application/json'));
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['title'], 'Tumis Kangkung');
        expect(body['main_ingred'], 'Kangkung');
        expect(body.containsKey('id'), isFalse);
        expect(body.containsKey('author'), isFalse);
        return http.Response(
          jsonEncode(recipeJson(id: 9, title: 'Tumis Kangkung')),
          201,
        );
      });
      final service = CommunityRecipeService(sessionClient: buildSession(mock));

      final created = await service.createRecipe(_draft);

      expect(created.id, 9);
      expect(created.title, 'Tumis Kangkung');
    });

    test('400 dipetakan ke fieldErrors per field', () async {
      final mock = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'title': ['Judul resep tidak boleh kosong.'],
            'image_url': ['Masukkan URL yang valid.'],
          }),
          400,
        );
      });
      final service = CommunityRecipeService(sessionClient: buildSession(mock));

      await expectLater(
        service.createRecipe(_draft),
        throwsA(
          isA<CommunityRecipeException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having(
                (e) => e.fieldErrors['title'],
                'title',
                'Judul resep tidak boleh kosong.',
              )
              .having(
                (e) => e.fieldErrors['image_url'],
                'image_url',
                'Masukkan URL yang valid.',
              ),
        ),
      );
    });
  });

  group('updateRecipe dan deleteRecipe', () {
    test('updateRecipe memanggil PUT /api/v1/recipes/<id>/', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'PUT');
        expect(request.url.path, '/api/v1/recipes/5/');
        return http.Response(
          jsonEncode(recipeJson(id: 5, title: 'Judul Baru')),
          200,
        );
      });
      final service = CommunityRecipeService(sessionClient: buildSession(mock));

      final updated = await service.updateRecipe(
        const CommunityRecipe(
          id: 5,
          title: 'Judul Baru',
          mainIngred: 'Nasi',
          description: 'd',
          ingredients: 'i',
          steps: 's',
        ),
      );

      expect(updated.title, 'Judul Baru');
    });

    test('updateRecipe tanpa id melempar exception', () async {
      final mock = MockClient((request) async => http.Response('{}', 200));
      final service = CommunityRecipeService(sessionClient: buildSession(mock));

      await expectLater(
        service.updateRecipe(_draft),
        throwsA(isA<CommunityRecipeException>()),
      );
    });

    test('deleteRecipe memanggil DELETE dan menerima 204', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'DELETE');
        expect(request.url.path, '/api/v1/recipes/5/');
        return http.Response('', 204);
      });
      final service = CommunityRecipeService(sessionClient: buildSession(mock));

      await service.deleteRecipe(5);
    });
  });

  group('pemetaan error', () {
    test('403 memakai pesan detail dari server', () async {
      final mock = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'detail': 'Kamu hanya boleh mengubah atau menghapus resep milikmu sendiri.',
          }),
          403,
        );
      });
      final service = CommunityRecipeService(sessionClient: buildSession(mock));

      await expectLater(
        service.deleteRecipe(1),
        throwsA(
          isA<CommunityRecipeException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.message, 'message', contains('milikmu sendiri')),
        ),
      );
    });

    test(
      '401 pada aksi tulis menghapus sesi dan memberi pesan login ulang',
      () async {
        final mock = MockClient((request) async {
          return http.Response(
            jsonEncode({'detail': 'Invalid or expired token.'}),
            401,
          );
        });
        final session = buildSession(mock);
        final service = CommunityRecipeService(sessionClient: session);

        await expectLater(
          service.createRecipe(_draft),
          throwsA(
            isA<CommunityRecipeException>().having(
              (e) => e.isUnauthorized,
              'isUnauthorized',
              isTrue,
            ),
          ),
        );
        expect(session.isAuthenticated, isFalse);
      },
    );

    test('404 memberi pesan resep tidak ditemukan', () async {
      final mock = MockClient((request) async {
        return http.Response(jsonEncode({'detail': 'Not found.'}), 404);
      });
      final service = CommunityRecipeService(sessionClient: buildSession(mock));

      await expectLater(
        service.fetchRecipe(99),
        throwsA(
          isA<CommunityRecipeException>().having(
            (e) => e.message,
            'message',
            contains('tidak ditemukan'),
          ),
        ),
      );
    });

    test('500 tidak membocorkan body mentah server', () async {
      final mock = MockClient((request) async {
        return http.Response('<html>Traceback secret</html>', 500);
      });
      final service = CommunityRecipeService(sessionClient: buildSession(mock));

      await expectLater(
        service.fetchRecipes(),
        throwsA(
          isA<CommunityRecipeException>()
              .having((e) => e.statusCode, 'statusCode', 500)
              .having(
                (e) => e.message,
                'message',
                isNot(contains('Traceback')),
              ),
        ),
      );
    });

    test('ClientException menjadi pesan gagal terhubung', () async {
      final mock = MockClient((request) async {
        throw http.ClientException('connection refused');
      });
      final service = CommunityRecipeService(sessionClient: buildSession(mock));

      await expectLater(
        service.fetchRecipes(),
        throwsA(
          isA<CommunityRecipeException>().having(
            (e) => e.message,
            'message',
            contains('Gagal terhubung'),
          ),
        ),
      );
    });

    test('timeout menjadi pesan melebihi batas waktu', () async {
      final mock = MockClient((request) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response('[]', 200);
      });
      final service = CommunityRecipeService(
        sessionClient: buildSession(
          mock,
          timeout: const Duration(milliseconds: 20),
        ),
      );

      await expectLater(
        service.fetchRecipes(),
        throwsA(
          isA<CommunityRecipeException>().having(
            (e) => e.message,
            'message',
            contains('batas waktu'),
          ),
        ),
      );
    });
  });
}
