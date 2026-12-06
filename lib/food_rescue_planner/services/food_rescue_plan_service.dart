import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/food_rescue_planner/models/food_rescue_plan.dart';

class FoodRescuePlanException implements Exception {
  final int? statusCode;
  final String message;
  final Map<String, String> fieldErrors;

  const FoodRescuePlanException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  @override
  String toString() => message;
}

class FoodRescuePlanService {
  final SaveBiteSessionClient session;

  FoodRescuePlanService(this.session);

  String get _api => '${session.baseUrl}/api/v1/rescue-plans/';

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
      throw const FoodRescuePlanException(
        'Koneksi ke server melebihi batas waktu. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const FoodRescuePlanException(
        'Gagal terhubung ke server. Periksa koneksi internet Anda.',
      );
    } catch (e) {
      if (e is FoodRescuePlanException) rethrow;

      throw const FoodRescuePlanException(
        'Terjadi gangguan jaringan saat menghubungi server.',
      );
    }
  }

  Map<String, dynamic> _decodeMap(http.Response response) {
    if (response.body.isEmpty) return const {};

    final decoded = jsonDecode(response.body);

    if (decoded is Map<String, dynamic>) return decoded;

    throw FoodRescuePlanException(
      'Format respons server tidak sesuai.',
      statusCode: response.statusCode,
    );
  }

  FoodRescuePlanException _error(http.Response response) {
    dynamic decoded;

    try {
      if (response.body.isNotEmpty) {
        decoded = jsonDecode(response.body);
      }
    } catch (_) {}

    String? detail;
    final fields = <String, String>{};

    if (decoded is Map<String, dynamic>) {
      if (decoded['detail'] != null) {
        detail = decoded['detail'].toString();
      }

      if (response.statusCode == 400) {
        for (final entry in decoded.entries) {
          if (entry.key == 'detail') continue;

          final value = entry.value;

          if (value is List && value.isNotEmpty) {
            fields[entry.key] = value.first.toString();
          } else if (value is String && value.isNotEmpty) {
            fields[entry.key] = value;
          }
        }
      }
    }

    switch (response.statusCode) {
      case 400:
        return FoodRescuePlanException(
          detail ??
              (fields.isNotEmpty
                  ? fields.values.first
                  : 'Data yang dikirim tidak valid.'),
          statusCode: 400,
          fieldErrors: fields,
        );
      case 401:
      case 403:
        return FoodRescuePlanException(
          detail ?? 'Akses ditolak. Silakan login terlebih dahulu.',
          statusCode: response.statusCode,
        );
      case 404:
        return FoodRescuePlanException(
          detail ?? 'Rencana penyelamatan makanan tidak ditemukan.',
          statusCode: 404,
        );
      default:
        return FoodRescuePlanException(
          detail ?? 'Terjadi kesalahan server (${response.statusCode}).',
          statusCode: response.statusCode,
        );
    }
  }

  /// READ: daftar rescue plan.
  Future<List<FoodRescuePlan>> fetchPlans() async {
    final response = await _send('GET', Uri.parse(_api));

    if (response.statusCode != 200) throw _error(response);

    final decoded = jsonDecode(response.body);

    // Mendukung respons list biasa maupun DRF pagination.
    final List results;

    if (decoded is List) {
      results = decoded;
    } else if (decoded is Map<String, dynamic> &&
        decoded['results'] is List) {
      results = decoded['results'];
    } else {
      throw FoodRescuePlanException(
        'Format daftar rencana penyelamatan makanan tidak sesuai.',
        statusCode: response.statusCode,
      );
    }

    return results
        .map(
          (item) => FoodRescuePlan.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  /// CREATE: membuat rescue plan.
  Future<FoodRescuePlan> createPlan({
    required String namaBahan,
    required int jumlah,
    required String satuan,
    required DateTime targetDate,
    required String metodeAksi,
    String notes = '',
  }) async {
    final response = await _send(
      'POST',
      Uri.parse(_api),
      body: {
        'nama_bahan': namaBahan,
        'jumlah': jumlah,
        'satuan': satuan,
        'target_date': _formatDate(targetDate),
        'metode_aksi': metodeAksi,
        'notes': notes,
      },
    );

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw _error(response);
    }

    return FoodRescuePlan.fromJson(_decodeMap(response));
  }

  /// UPDATE sebagian: mengubah rescue plan.
  Future<FoodRescuePlan> updatePlan(
    int id,
    Map<String, dynamic> data,
  ) async {
    final response = await _send(
      'PATCH',
      Uri.parse('$_api$id/'),
      body: data,
    );

    if (response.statusCode != 200) throw _error(response);

    return FoodRescuePlan.fromJson(_decodeMap(response));
  }

  /// DELETE: menghapus rescue plan.
  Future<void> deletePlan(int id) async {
    final response = await _send(
      'DELETE',
      Uri.parse('$_api$id/'),
    );

    if (response.statusCode != 204 && response.statusCode != 200) {
      throw _error(response);
    }
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }
}