import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:savebite_mobile/katalog/models/recipe.dart';
import 'package:savebite_mobile/katalog/models/saved_recipe.dart';
import 'package:savebite_mobile/katalog/services/katalog_session.dart';

/// Base URL default backend Django SaveBite di PWS.
/// Bisa diubah saat build/run dengan `--dart-define=SAVEBITE_BASE_URL=...`.
const String defaultSaveBiteBaseUrl = String.fromEnvironment(
  'SAVEBITE_BASE_URL',
  defaultValue: 'https://reshandy-taftazani-savebite.pws.cs.ui.ac.id',
);

/// Exception saat panggilan API Katalog gagal atau mengembalikan status non-2xx.
class KatalogApiException implements Exception {
  final int statusCode;
  final String message;

  const KatalogApiException(this.statusCode, this.message);

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Layanan HTTP untuk modul Katalog (`/api/v1/katalog/` dan `/api/v1/auth/token/`).
class KatalogApiService {
  final String baseUrl;
  final http.Client _client;
  final KatalogSession _session;
  final Duration timeout;

  KatalogApiService({
    String? baseUrl,
    http.Client? client,
    KatalogSession? session,
    this.timeout = const Duration(seconds: 15),
  }) : baseUrl = _normalizeBaseUrl(baseUrl ?? defaultSaveBiteBaseUrl),
       _client = client ?? http.Client(),
       _session = session ?? katalogSession;

  static String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Map<String, String> _buildHeaders({
    bool includeJson = false,
    bool includeAuth = true,
  }) {
    final headers = <String, String>{'Accept': 'application/json'};
    if (includeJson) {
      headers['Content-Type'] = 'application/json';
    }
    final token = _session.token;
    if (includeAuth && token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Token $token';
    }
    return headers;
  }

  Future<http.Response> _send(
    Future<http.Response> Function() requestFn,
  ) async {
    try {
      return await requestFn().timeout(timeout);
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

  void _handleResponse(http.Response response) {
    if (response.statusCode == 401) {
      _session.clear();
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
    return utf8.decode(response.bodyBytes);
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
          if (value is List && value.isNotEmpty) {
            return value.first.toString();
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

  /// Login dengan username dan password untuk memperoleh token API.
  Future<String> login({
    required String username,
    required String password,
  }) async {
    final uri = Uri.parse('$baseUrl/api/v1/auth/token/');
    final response = await _send(
      () => _client.post(
        uri,
        headers: _buildHeaders(includeJson: true, includeAuth: false),
        body: jsonEncode({'username': username, 'password': password}),
      ),
    );
    _handleResponse(response);

    final data = jsonDecode(_decodeBody(response)) as Map<String, dynamic>;
    final token = (data['token'] ?? '').toString();
    if (token.isEmpty) {
      throw const KatalogApiException(
        500,
        'Server tidak mengembalikan token login.',
      );
    }

    _session.setSession(token: token, username: username);
    return token;
  }

  /// Menghapus token aktif dari sesi lokal.
  void logout() {
    _session.clear();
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
    final response = await _send(
      () => _client.get(uri, headers: _buildHeaders(includeAuth: false)),
    );
    _handleResponse(response);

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
    final response = await _send(
      () => _client.get(uri, headers: _buildHeaders()),
    );
    _handleResponse(response);

    final decoded = jsonDecode(_decodeBody(response)) as Map<String, dynamic>;
    return RecipeDetail.fromJson(decoded);
  }

  /// Mengambil daftar resep tersimpan milik pengguna yang sedang login.
  Future<List<SavedRecipe>> getBookmarks() async {
    final uri = Uri.parse('$baseUrl/api/v1/katalog/bookmarks/');
    final response = await _send(
      () => _client.get(uri, headers: _buildHeaders()),
    );
    _handleResponse(response);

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
      () => _client.post(
        uri,
        headers: _buildHeaders(includeJson: true),
        body: jsonEncode({'meal_id': mealId}),
      ),
    );
    _handleResponse(response);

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
      () => _client.patch(
        uri,
        headers: _buildHeaders(includeJson: true),
        body: jsonEncode({'note': note}),
      ),
    );
    _handleResponse(response);

    final decoded = jsonDecode(_decodeBody(response)) as Map<String, dynamic>;
    return SavedRecipe.fromJson(decoded);
  }

  /// Menghapus resep dari daftar bookmark (respons 204 tanpa body).
  Future<void> deleteBookmark(int bookmarkId) async {
    final uri = Uri.parse('$baseUrl/api/v1/katalog/bookmarks/$bookmarkId/');
    final response = await _send(
      () => _client.delete(uri, headers: _buildHeaders()),
    );
    _handleResponse(response);
  }
}
