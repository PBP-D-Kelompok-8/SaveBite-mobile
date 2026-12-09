import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/resep_komunitas/models/community_recipe.dart';

/// Error dari web service resep komunitas, dengan pesan yang ramah pengguna.
class CommunityRecipeException implements Exception {
  const CommunityRecipeException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;

  /// Error validasi per field dari DRF (`{"title": ["..."]}`), nilainya pesan pertama.
  final Map<String, String> fieldErrors;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Pemanggilan asinkron ke `/api/v1/recipes/` (Django REST Framework).
class CommunityRecipeService {
  CommunityRecipeService({required this.sessionClient});

  final SaveBiteSessionClient sessionClient;

  String get _collectionUrl => '${sessionClient.baseUrl}/api/v1/recipes/';

  Uri _detailUri(int id) => Uri.parse('$_collectionUrl$id/');

  /// GET /api/v1/recipes/?q=...
  Future<List<CommunityRecipe>> fetchRecipes({String? query}) async {
    final trimmed = query?.trim() ?? '';
    final uri = Uri.parse(_collectionUrl)
        .replace(queryParameters: trimmed.isEmpty ? null : {'q': trimmed});
    final response = await _getPublic(uri);
    final decoded = _decode(response);
    final items = decoded is Map<String, dynamic>
        ? decoded['results']
        : decoded;
    if (items is! List) {
      throw const CommunityRecipeException(
        'Format respons server tidak dikenali.',
      );
    }
    return items
        .whereType<Map<String, dynamic>>()
        .map(CommunityRecipe.fromJson)
        .toList();
  }

  /// GET /api/v1/recipes/id/
  Future<CommunityRecipe> fetchRecipe(int id) async {
    final response = await _getPublic(_detailUri(id));
    return _parseRecipe(response);
  }

  /// POST /api/v1/recipes/ (wajib login).
  Future<CommunityRecipe> createRecipe(CommunityRecipe recipe) async {
    final response = await _send(
      'POST',
      Uri.parse(_collectionUrl),
      body: recipe.toJson(),
    );
    _ensureSuccess(response);
    return _parseRecipe(response);
  }

  /// PUT /api/v1/recipes/id/ (hanya pemilik resep).
  Future<CommunityRecipe> updateRecipe(CommunityRecipe recipe) async {
    final id = recipe.id;
    if (id == null) {
      throw const CommunityRecipeException('Resep belum memiliki ID.');
    }
    final response = await _send('PUT', _detailUri(id), body: recipe.toJson());
    _ensureSuccess(response);
    return _parseRecipe(response);
  }

  /// DELETE /api/v1/recipes/id/ (hanya pemilik resep).
  Future<void> deleteRecipe(int id) async {
    final response = await _send('DELETE', _detailUri(id));
    _ensureSuccess(response);
  }

  /// GET publik. Kalau token yang tersimpan sudah kedaluwarsa, server membalas
  /// 401 dan `SaveBiteSessionClient` menghapus sesi. Karena resep bersifat
  /// publik, request diulang sekali tanpa token.
  Future<http.Response> _getPublic(Uri uri) async {
    var response = await _send('GET', uri);
    if (response.statusCode == 401) {
      response = await _send('GET', uri, includeAuth: false);
    }
    _ensureSuccess(response);
    return response;
  }

  Future<http.Response> _send(
    String method,
    Uri uri, {
    Map<String, dynamic>? body,
    bool includeAuth = true,
  }) async {
    try {
      return await sessionClient.send(
        method: method,
        uri: uri,
        contentType: body != null ? 'application/json' : null,
        body: body != null ? jsonEncode(body) : null,
        includeAuth: includeAuth,
      );
    } on TimeoutException {
      throw const CommunityRecipeException(
        'Koneksi ke server melebihi batas waktu. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const CommunityRecipeException(
        'Gagal terhubung ke server. Periksa koneksi internet kamu.',
      );
    }
  }

  CommunityRecipe _parseRecipe(http.Response response) {
    final decoded = _decode(response);
    if (decoded is! Map<String, dynamic>) {
      throw const CommunityRecipeException(
        'Format respons server tidak dikenali.',
      );
    }
    return CommunityRecipe.fromJson(decoded);
  }

  Object? _decode(http.Response response) {
    final raw = utf8.decode(response.bodyBytes, allowMalformed: true).trim();
    if (raw.isEmpty) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw _buildException(response);
  }

  /// Memetakan status HTTP ke pesan ramah. Body mentah tidak ditampilkan
  /// supaya halaman error HTML/stack trace server tidak bocor ke pengguna.
  CommunityRecipeException _buildException(http.Response response) {
    final status = response.statusCode;
    final decoded = _decode(response);
    final fieldErrors = <String, String>{};
    String? detail;

    if (decoded is Map<String, dynamic>) {
      for (final entry in decoded.entries) {
        final value = entry.value;
        String text = '';
        if (value is List) {
          text = value
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .join(' ');
        } else if (value is String) {
          text = value.trim();
        }
        if (text.isEmpty) continue;
        if (entry.key == 'detail') {
          detail = text;
        } else {
          fieldErrors[entry.key] = text;
        }
      }
    }

    switch (status) {
      case 400:
        return CommunityRecipeException(
          'Data resep belum valid. Periksa kembali isian kamu.',
          statusCode: status,
          fieldErrors: fieldErrors,
        );
      case 401:
        return CommunityRecipeException(
          'Sesi kamu berakhir. Silakan login lagi.',
          statusCode: status,
        );
      case 403:
        return CommunityRecipeException(
          detail ?? 'Kamu tidak punya izin untuk melakukan aksi ini.',
          statusCode: status,
        );
      case 404:
        return CommunityRecipeException(
          'Resep tidak ditemukan. Mungkin sudah dihapus.',
          statusCode: status,
        );
      case 429:
        return CommunityRecipeException(
          'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.',
          statusCode: status,
        );
      default:
        if (status >= 500) {
          return CommunityRecipeException(
            'Server sedang bermasalah. Coba lagi beberapa saat lagi.',
            statusCode: status,
          );
        }
        return CommunityRecipeException(
          'Permintaan gagal (kode $status).',
          statusCode: status,
        );
    }
  }
}
