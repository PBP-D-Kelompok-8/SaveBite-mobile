import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:savebite_mobile/jurnal_makanan/models/food_log.dart';
import 'package:savebite_mobile/request_board/services/session_client.dart';

/// Error dari API jurnal (jaringan, validasi, belum login, dll).
class FoodLogException implements Exception {
  final int? statusCode;
  final String message;
  final Map<String, String> fieldErrors;

  const FoodLogException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  @override
  String toString() => message;
}

/// Satu halaman hasil list (API paginated).
class FoodLogPage {
  final List<FoodLog> logs;
  final int count;
  final bool hasNext;

  const FoodLogPage({
    required this.logs,
    required this.count,
    required this.hasNext,
  });
}

class FoodLogService {
  final SaveBiteSessionClient session;

  FoodLogService(this.session);

  String get _api => '${session.baseUrl}/jurnal/api/v1/food-logs/';

  Future<http.Response> _send(
    String method,
    Uri uri, {
    Map<String, dynamic>? body,
  }) async {
    try {
      return await session.send(
        method: method,
        uri: uri,
        contentType: body != null ? 'application/json' : null,
        body: body != null ? jsonEncode(body) : null,
      );
    } on TimeoutException {
      throw const FoodLogException(
        'Koneksi ke server melebihi batas waktu. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const FoodLogException(
        'Gagal terhubung ke server. Periksa koneksi internet Anda.',
      );
    } catch (_) {
      throw const FoodLogException(
        'Terjadi gangguan jaringan saat menghubungi server.',
      );
    }
  }

  Map<String, dynamic> _decodeMap(http.Response r) {
    if (r.body.isEmpty) return const {};
    dynamic d;
    try {
      d = jsonDecode(r.body);
    } on FormatException {
      throw FoodLogException(
        'Server mengirim respons yang tidak dapat dibaca.',
        statusCode: r.statusCode,
      );
    }
    if (d is Map) return Map<String, dynamic>.from(d);
    throw FoodLogException(
      'Format respons server tidak sesuai.',
      statusCode: r.statusCode,
    );
  }

  FoodLogException _error(http.Response r) {
    dynamic d;
    try {
      if (r.body.isNotEmpty) d = jsonDecode(r.body);
    } catch (_) {}

    String? detail;
    final fields = <String, String>{};
    if (d is Map<String, dynamic>) {
      if (d['detail'] != null) detail = d['detail'].toString();
      if (r.statusCode == 400) {
        for (final e in d.entries) {
          if (e.key == 'detail') continue;
          final v = e.value;
          if (v is List && v.isNotEmpty) {
            fields[e.key] = v.first.toString();
          } else if (v is String && v.isNotEmpty) {
            fields[e.key] = v;
          }
        }
      }
    }

    switch (r.statusCode) {
      case 400:
        return FoodLogException(
          detail ??
              (fields.isNotEmpty
                  ? fields.values.first
                  : 'Data yang dikirim tidak valid.'),
          statusCode: 400,
          fieldErrors: fields,
        );
      case 401:
      case 403:
        return FoodLogException(
          detail ?? 'Akses ditolak. Silakan login terlebih dahulu.',
          statusCode: r.statusCode,
        );
      case 404:
        return FoodLogException(
          detail ?? 'Catatan tidak ditemukan.',
          statusCode: 404,
        );
      case 429:
        return FoodLogException(
          detail ?? 'Terlalu banyak permintaan. Coba lagi sebentar.',
          statusCode: 429,
        );
      default:
        return FoodLogException(
          detail ?? 'Terjadi kesalahan server (${r.statusCode}).',
          statusCode: r.statusCode,
        );
    }
  }

  /// READ: daftar log (GET /food-logs/), terpaginasi.
  Future<FoodLogPage> fetchLogs({
    int page = 1,
    String? status,
    String? query,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    String formatDate(DateTime date) {
      final month = date.month.toString().padLeft(2, '0');
      final day = date.day.toString().padLeft(2, '0');
      return '${date.year}-$month-$day';
    }

    final params = <String, String>{
      'page': '$page',
      if (status != null && status.isNotEmpty) 'status': status,
      if (query != null && query.trim().isNotEmpty) 'query': query.trim(),
      if (dateFrom != null) 'date_from': formatDate(dateFrom),
      if (dateTo != null) 'date_to': formatDate(dateTo),
    };
    final uri = Uri.parse(_api).replace(queryParameters: params);
    final res = await _send('GET', uri);
    if (res.statusCode != 200) throw _error(res);

    final json = _decodeMap(res);
    final rawResults = json['results'];
    if (rawResults != null && rawResults is! List) {
      throw const FoodLogException('Daftar catatan dari server tidak valid.');
    }
    final List results = rawResults as List? ?? const [];
    return FoodLogPage(
      logs: results
          .map((e) => FoodLog.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      count: json['count'] ?? results.length,
      hasNext: json['next'] != null,
    );
  }

  /// READ: ringkasan success rate (GET /food-logs/summary/).
  Future<FoodLogSummary> fetchSummary() async {
    final res = await _send('GET', Uri.parse('${_api}summary/'));
    if (res.statusCode != 200) throw _error(res);
    return FoodLogSummary.fromJson(_decodeMap(res));
  }

  /// CREATE (POST /food-logs/).
  Future<FoodLog> createLog({
    required String foodName,
    required int quantity,
    required String unit,
    required String status,
    String notes = '',
  }) async {
    final res = await _send(
      'POST',
      Uri.parse(_api),
      body: {
        'food_name': foodName,
        'quantity': quantity,
        'unit': unit,
        'status': status,
        'notes': notes,
      },
    );
    if (res.statusCode != 201 && res.statusCode != 200) throw _error(res);
    return FoodLog.fromJson(_decodeMap(res));
  }

  /// UPDATE sebagian (`PATCH /food-logs/<id>/`).
  Future<FoodLog> updateLog(int id, Map<String, dynamic> data) async {
    final res = await _send('PATCH', Uri.parse('$_api$id/'), body: data);
    if (res.statusCode != 200) throw _error(res);
    return FoodLog.fromJson(_decodeMap(res));
  }

  /// DELETE (`DELETE /food-logs/<id>/`).
  Future<void> deleteLog(int id) async {
    final res = await _send('DELETE', Uri.parse('$_api$id/'));
    if (res.statusCode != 204 && res.statusCode != 200) throw _error(res);
  }
}
