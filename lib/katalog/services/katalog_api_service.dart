import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/katalog/models/recipe.dart';
import 'package:savebite_mobile/katalog/models/saved_recipe.dart';

/// Exception saat panggilan API Katalog gagal atau mengembalikan status non-2xx.
class KatalogApiException implements Exception {
  final int statusCode;
  final String message;

  const KatalogApiException(this.statusCode, this.message);

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Layanan HTTP untuk modul Katalog (`/api/v1/katalog/`).
class KatalogApiService {
  final SaveBiteSessionClient sessionClient;

  KatalogApiService({SaveBiteSessionClient? sessionClient})
    : sessionClient = sessionClient ?? SaveBiteSessionClient();

  String get baseUrl => sessionClient.baseUrl;

  Future<http.Response> _send({
    required String method,
    required Uri uri,
    String? body,
    String? contentType,
    bool includeAuth = true,
  }) async {
    try {
      return await sessionClient.send(
        method: method,
        uri: uri,
        body: body,
        contentType: contentType,
        includeAuth: includeAuth,
      );
    } on TimeoutException {
      throw const KatalogApiException(
        0,
        'Koneksi ke server habis waktu. Coba lagi nanti.',
      );
    } on http.ClientException {
      throw const KatalogApiException(
        0,
        'Gagal terhubung ke server. Periksa koneksi internet kamu.',
      );
    }
  }

  Future<void> _handleResponse(http.Response response) async {
    if (response.statusCode == 401) {
      if (sessionClient.isAuthenticated) {
        await sessionClient.clearSession();
      }
      throw KatalogApiException(
        401,
        _extractErrorMessage(
          response,
          fallback: 'Sesi login berakhir. Silakan login kembali.',
        ),
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw KatalogApiException(
        response.statusCode,
        _extractErrorMessage(response),
      );
    }
  }

  String _decodeBody(http.Response response) {
    return utf8.decode(response.bodyBytes, allowMalformed: true);
  }

  String _extractErrorMessage(http.Response response, {String? fallback}) {
    final defaultMessage =
        fallback ??
        'Terjadi kesalahan pada server (kode ${response.statusCode}).';

    final body = _decodeBody(response);
    if (body.trim().isEmpty) {
      return defaultMessage;
    }

    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];
        if (detail is String && detail.trim().isNotEmpty) {
          return detail.trim();
        }
        for (final entry in decoded.entries) {
          final value = entry.value;
          if (value is List) {
            for (final item in value) {
              if (item == null) continue;
              final text = item.toString().trim();
              if (text.isNotEmpty) {
                return text;
              }
            }
          }
          if (value is String && value.trim().isNotEmpty) {
            return value.trim();
          }
        }
      }
    } on FormatException {
      return defaultMessage;
    }

    return defaultMessage;
  }

  /// Mencari resep publik berdasarkan nama dan/atau maksimal tiga bahan sisa.
  Future<List<RecipeSummary>> searchRecipes({
    String query = '',
    String ingredients = '',
  }) async {
    final params = <String, String>{};
    if (query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }
    if (ingredients.trim().isNotEmpty) {
      params['ingredients'] = ingredients.trim();
    }

    final uri = Uri.parse('$baseUrl/api/v1/katalog/recipes/')
        .replace(queryParameters: params.isEmpty ? null : params);
    final response = await _send(method: 'GET', uri: uri, includeAuth: false);
    await _handleResponse(response);

    final decoded = jsonDecode(_decodeBody(response)) as List<dynamic>;
    final results = <RecipeSummary>[];
    for (final item in decoded) {
      if (item is Map<String, dynamic>) {
        results.add(RecipeSummary.fromJson(item));
      }
    }
    return results;
  }

  /// Mengambil detail satu resep beserta status bookmark milik pengguna aktif.
  Future<RecipeDetail> getRecipeDetail(String mealId) async {
    final encodedId = Uri.encodeComponent(mealId.trim());
    final uri = Uri.parse('$baseUrl/api/v1/katalog/recipes/$encodedId/');
    final wasAuthenticated = sessionClient.isAuthenticated;
    var response = await _send(method: 'GET', uri: uri);
    if (wasAuthenticated && response.statusCode == 401) {
      response = await _send(method: 'GET', uri: uri, includeAuth: false);
    }
    await _handleResponse(response);

    final decoded = jsonDecode(_decodeBody(response)) as Map<String, dynamic>;
    return RecipeDetail.fromJson(decoded);
  }

  /// Mengambil daftar resep tersimpan milik pengguna yang sedang login.
  Future<List<SavedRecipe>> getBookmarks() async {
    final uri = Uri.parse('$baseUrl/api/v1/katalog/bookmarks/');
    final response = await _send(method: 'GET', uri: uri);
    await _handleResponse(response);

    final decoded = jsonDecode(_decodeBody(response)) as List<dynamic>;
    final bookmarks = <SavedRecipe>[];
    for (final item in decoded) {
      if (item is Map<String, dynamic>) {
        bookmarks.add(SavedRecipe.fromJson(item));
      }
    }
    return bookmarks;
  }

  /// Menyimpan resep ke daftar bookmark (mengembalikan data bookmark 200/201).
  Future<SavedRecipe> saveBookmark(String mealId) async {
    final uri = Uri.parse('$baseUrl/api/v1/katalog/bookmarks/');
    final response = await _send(
      method: 'POST',
      uri: uri,
      contentType: 'application/json',
      body: jsonEncode({'meal_id': mealId}),
    );
    await _handleResponse(response);

    final decoded = jsonDecode(_decodeBody(response)) as Map<String, dynamic>;
    return SavedRecipe.fromJson(decoded);
  }

  /// Mengubah catatan pribadi pada resep yang sudah disimpan.
  Future<SavedRecipe> updateBookmarkNote({
    required int bookmarkId,
    required String note,
  }) async {
    final uri = Uri.parse('$baseUrl/api/v1/katalog/bookmarks/$bookmarkId/');
    final response = await _send(
      method: 'PATCH',
      uri: uri,
      contentType: 'application/json',
      body: jsonEncode({'note': note}),
    );
    await _handleResponse(response);

    final decoded = jsonDecode(_decodeBody(response)) as Map<String, dynamic>;
    return SavedRecipe.fromJson(decoded);
  }

  /// Menghapus resep dari daftar bookmark (respons 204 tanpa body).
  Future<void> deleteBookmark(int bookmarkId) async {
    final uri = Uri.parse('$baseUrl/api/v1/katalog/bookmarks/$bookmarkId/');
    final response = await _send(method: 'DELETE', uri: uri);
    await _handleResponse(response);
  }
}
