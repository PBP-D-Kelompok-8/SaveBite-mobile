import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Base URL default untuk backend Django SaveBite di PWS.
/// Dapat di-override saat build/run dengan:
/// `--dart-define=SAVEBITE_BASE_URL=http://127.0.0.1:8000`
const String defaultSaveBiteBaseUrl = String.fromEnvironment(
  'SAVEBITE_BASE_URL',
  defaultValue: 'https://reshandy-taftazani-savebite.pws.cs.ui.ac.id',
);

/// Menghasilkan UUID v4 acak (RFC 4122) menggunakan [Random.secure]
/// untuk header `Idempotency-Key` pada pembuatan request.
String generateUuidV4([Random? random]) {
  final rng = random ?? Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));

  // Set version 4 (0100xxxx)
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  // Set variant RFC 4122 (10xxxxxx)
  bytes[8] = (bytes[8] & 0x3f) | 0x80;

  String hex(int byte) => byte.toRadixString(16).padLeft(2, '0');

  return '${hex(bytes[0])}${hex(bytes[1])}${hex(bytes[2])}${hex(bytes[3])}-'
      '${hex(bytes[4])}${hex(bytes[5])}-'
      '${hex(bytes[6])}${hex(bytes[7])}-'
      '${hex(bytes[8])}${hex(bytes[9])}-'
      '${hex(bytes[10])}${hex(bytes[11])}${hex(bytes[12])}${hex(bytes[13])}${hex(bytes[14])}${hex(bytes[15])}';
}

/// Exception saat login, registrasi, atau pengelolaan sesi gagal.
class SaveBiteAuthException implements Exception {
  final String message;
  final Map<String, List<String>> fieldErrors;
  final int? statusCode;

  const SaveBiteAuthException(
    this.message, {
    this.fieldErrors = const {},
    this.statusCode,
  });

  String? firstErrorFor(String field) {
    final errors = fieldErrors[field];
    if (errors == null || errors.isEmpty) {
      return null;
    }
    return errors.first;
  }

  @override
  String toString() => message;
}

/// Client HTTP global berbasis Token Authentication (`Authorization: Token <token>`)
/// untuk seluruh modul aplikasi Flutter SaveBite.
///
/// Mengelola token login, identitas pengguna (`user_id`, `username`), dan
/// persistensi sesi ke [SharedPreferences].
class SaveBiteSessionClient extends ChangeNotifier {
  static const String _tokenStorageKey = 'savebite.auth.token';
  static const String _userIdStorageKey = 'savebite.auth.user_id';
  static const String _usernameStorageKey = 'savebite.auth.username';

  final String baseUrl;
  final http.Client _httpClient;
  final Future<SharedPreferences> Function() _preferencesProvider;
  final Duration timeout;

  String? _token;
  int? _currentUserId;
  String? _currentUsername;
  bool _isRestoring = false;
  bool _hasRestored = false;

  SaveBiteSessionClient({
    String? baseUrl,
    http.Client? httpClient,
    Future<SharedPreferences> Function()? preferencesProvider,
    this.timeout = const Duration(seconds: 15),
  }) : baseUrl = _normalizeBaseUrl(baseUrl ?? defaultSaveBiteBaseUrl),
       _httpClient = httpClient ?? http.Client(),
       _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  static String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  /// Token autentikasi aktif (`null` bila tamu / belum login).
  String? get token => _token;

  /// ID pengguna yang sedang login (`null` bila tamu / belum login).
  int? get currentUserId => _currentUserId;

  /// Username pengguna yang sedang login (`null` bila tamu / belum login).
  String? get currentUsername => _currentUsername;

  /// Bernilai `true` apabila client memiliki token aktif.
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  /// Bernilai `true` saat sedang memuat ulang sesi dari penyimpanan lokal.
  bool get isRestoring => _isRestoring;

  /// Bernilai `true` setelah proses [restoreSession] pernah selesai dijalankan.
  bool get hasRestored => _hasRestored;

  /// Memuat ulang sesi tersimpan (`token`, `user_id`, `username`) dari [SharedPreferences].
  Future<void> restoreSession() async {
    if (_isRestoring) {
      return;
    }

    _isRestoring = true;
    try {
      final prefs = await _preferencesProvider();
      final savedToken = prefs.getString(_tokenStorageKey)?.trim();
      final savedUserId = prefs.getInt(_userIdStorageKey);
      final savedUsername = prefs.getString(_usernameStorageKey)?.trim();

      if (savedToken != null && savedToken.isNotEmpty) {
        _token = savedToken;
        _currentUserId = savedUserId;
        _currentUsername = (savedUsername != null && savedUsername.isNotEmpty)
            ? savedUsername
            : null;
      }
    } catch (_) {
      // Abaikan kegagalan penyimpanan lokal (misalnya di lingkungan test tanpa mock).
    } finally {
      _isRestoring = false;
      _hasRestored = true;
      notifyListeners();
    }
  }

  /// Mengatur sesi secara manual (berguna untuk pemulihan sesi atau pengujian).
  ///
  /// Parameter [sessionId] dan [csrfToken] tetap disediakan untuk kompatibilitas
  /// mundur dengan kode/test lama.
  void setSession({
    String? token,
    String? sessionId,
    String? csrfToken,
    int? userId,
    String? username,
    bool persist = false,
  }) {
    final effectiveToken = (token ?? sessionId)?.trim();
    _token = (effectiveToken != null && effectiveToken.isNotEmpty)
        ? effectiveToken
        : null;
    _currentUserId = _token != null ? userId : null;
    final cleanUsername = username?.trim();
    _currentUsername =
        (_token != null && cleanUsername != null && cleanUsername.isNotEmpty)
        ? cleanUsername
        : null;
    notifyListeners();

    if (persist) {
      unawaited(_persistSession());
    }
  }

  /// Login ke endpoint `POST /api/v1/auth/token/` menggunakan JSON
  /// `{"username": ..., "password": ...}` dan menyimpan `token`, `user_id`,
  /// serta `username` ke memori dan [SharedPreferences].
  Future<void> login({
    required String username,
    required String password,
  }) async {
    final trimmedUsername = username.trim();
    final uri = Uri.parse('$baseUrl/api/v1/auth/token/');

    final response = await _sendAuthRequest(
      uri: uri,
      body: {'username': trimmedUsername, 'password': password},
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      await _applyAuthResponse(response, fallbackUsername: trimmedUsername);
      return;
    }

    throw _buildAuthException(
      response,
      fallbackMessage: 'Username atau password salah. Silakan coba lagi.',
    );
  }

  /// Mendaftarkan akun baru ke endpoint `POST /api/v1/auth/register/` dan
  /// langsung login menggunakan token yang dikembalikan server.
  Future<void> register({
    required String username,
    required String password,
    String? passwordConfirm,
  }) async {
    final trimmedUsername = username.trim();
    final uri = Uri.parse('$baseUrl/api/v1/auth/register/');

    final payload = <String, dynamic>{
      'username': trimmedUsername,
      'password': password,
      'password_confirm': ?passwordConfirm,
    };

    final response = await _sendAuthRequest(uri: uri, body: payload);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      await _applyAuthResponse(response, fallbackUsername: trimmedUsername);
      return;
    }

    throw _buildAuthException(
      response,
      fallbackMessage: 'Pendaftaran gagal. Periksa kembali data yang dimasukkan.',
    );
  }

  /// Mengambil profil pengguna aktif dari `GET /api/v1/auth/me/` untuk
  /// memastikan token masih valid dan menyinkronkan `user_id` serta `username`.
  Future<void> fetchMe() async {
    if (!isAuthenticated) {
      return;
    }

    final uri = Uri.parse('$baseUrl/api/v1/auth/me/');
    final response = await send(method: 'GET', uri: uri);

    if (response.statusCode == 200) {
      final decoded = _decodeJsonMap(response);
      if (decoded != null) {
        final parsedUserId = _parseInt(decoded['user_id'] ?? decoded['id']);
        final parsedUsername = decoded['username']?.toString().trim();
        if (parsedUserId != null) {
          _currentUserId = parsedUserId;
        }
        if (parsedUsername != null && parsedUsername.isNotEmpty) {
          _currentUsername = parsedUsername;
        }
        await _persistSession();
        notifyListeners();
      }
      return;
    }

    if (response.statusCode == 401) {
      await clearSession();
    }
  }

  /// Logout dari aplikasi dengan menghapus token dan identitas pengguna
  /// dari memori serta penyimpanan lokal.
  Future<void> logout() async {
    await clearSession();
  }

  /// Menghapus token dan identitas pengguna di memori serta [SharedPreferences].
  Future<void> clearSession() async {
    final hadState =
        _token != null || _currentUserId != null || _currentUsername != null;
    _token = null;
    _currentUserId = null;
    _currentUsername = null;
    if (hadState) {
      notifyListeners();
    }

    try {
      final prefs = await _preferencesProvider();
      await prefs.remove(_tokenStorageKey);
      await prefs.remove(_userIdStorageKey);
      await prefs.remove(_usernameStorageKey);
    } catch (_) {
      // Abaikan jika penyimpanan lokal tidak tersedia di lingkungan test.
    }
  }

  /// Mengirim HTTP request dengan header `Accept: application/json` dan
  /// `Authorization: Token <token>` otomatis bila pengguna sedang login.
  Future<http.Response> send({
    required String method,
    required Uri uri,
    String? body,
    String? contentType,
    Map<String, String>? extraHeaders,
    bool includeAuth = true,
  }) async {
    final upperMethod = method.toUpperCase();
    final sentAuthToken = includeAuth && isAuthenticated;
    final request = http.Request(upperMethod, uri);
    request.headers.addAll(
      _buildHeaders(
        contentType: contentType,
        includeAuth: sentAuthToken,
        extraHeaders: extraHeaders,
      ),
    );

    if (body != null) {
      request.body = body;
    }

    final streamed = await _httpClient.send(request).timeout(timeout);
    final response = await http.Response.fromStream(streamed);

    if (sentAuthToken && response.statusCode == 401) {
      await clearSession();
    }

    return response;
  }

  Future<http.Response> _sendAuthRequest({
    required Uri uri,
    required Map<String, dynamic> body,
  }) async {
    try {
      return await send(
        method: 'POST',
        uri: uri,
        contentType: 'application/json',
        body: jsonEncode(body),
        includeAuth: false,
      );
    } on TimeoutException {
      throw const SaveBiteAuthException(
        'Koneksi ke server habis waktu. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const SaveBiteAuthException(
        'Gagal terhubung ke server. Periksa koneksi internet kamu.',
      );
    }
  }

  Future<void> _applyAuthResponse(
    http.Response response, {
    required String fallbackUsername,
  }) async {
    final decoded = _decodeJsonMap(response);
    final tokenValue = decoded?['token']?.toString().trim() ?? '';
    if (tokenValue.isEmpty) {
      throw SaveBiteAuthException(
        'Server tidak mengembalikan token login yang valid.',
        statusCode: response.statusCode,
      );
    }

    final parsedUserId = _parseInt(decoded?['user_id'] ?? decoded?['id']);
    final parsedUsername = decoded?['username']?.toString().trim();

    _token = tokenValue;
    _currentUserId = parsedUserId;
    _currentUsername = (parsedUsername != null && parsedUsername.isNotEmpty)
        ? parsedUsername
        : (fallbackUsername.isNotEmpty ? fallbackUsername : null);

    await _persistSession();
    notifyListeners();
  }

  Future<void> _persistSession() async {
    try {
      final prefs = await _preferencesProvider();
      if (_token != null && _token!.isNotEmpty) {
        await prefs.setString(_tokenStorageKey, _token!);
      } else {
        await prefs.remove(_tokenStorageKey);
      }

      if (_currentUserId != null) {
        await prefs.setInt(_userIdStorageKey, _currentUserId!);
      } else {
        await prefs.remove(_userIdStorageKey);
      }

      if (_currentUsername != null && _currentUsername!.isNotEmpty) {
        await prefs.setString(_usernameStorageKey, _currentUsername!);
      } else {
        await prefs.remove(_usernameStorageKey);
      }
    } catch (_) {
      // Abaikan kegagalan penyimpanan lokal di lingkungan test tanpa mock.
    }
  }

  Map<String, String> _buildHeaders({
    String? contentType,
    bool includeAuth = true,
    Map<String, String>? extraHeaders,
  }) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };

    if (contentType != null) {
      headers['Content-Type'] = contentType;
    }

    if (includeAuth && isAuthenticated) {
      headers['Authorization'] = 'Token $_token';
    }

    if (extraHeaders != null) {
      headers.addAll(extraHeaders);
    }

    return headers;
  }

  Map<String, dynamic>? _decodeJsonMap(http.Response response) {
    final raw = utf8.decode(response.bodyBytes, allowMalformed: true).trim();
    if (raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  SaveBiteAuthException _buildAuthException(
    http.Response response, {
    required String fallbackMessage,
  }) {
    if (response.statusCode == 429) {
      return SaveBiteAuthException(
        'Terlalu banyak percobaan. Silakan tunggu sebentar lalu coba lagi.',
        statusCode: response.statusCode,
      );
    }

    final decoded = _decodeJsonMap(response);
    if (decoded == null) {
      return SaveBiteAuthException(
        fallbackMessage,
        statusCode: response.statusCode,
      );
    }

    final fieldErrors = <String, List<String>>{};
    String? topMessage;

    final detail = decoded['detail'];
    if (detail is String && detail.trim().isNotEmpty) {
      topMessage = detail.trim();
    }

    for (final entry in decoded.entries) {
      if (entry.key == 'detail') continue;
      final value = entry.value;
      if (value is List) {
        final messages = value
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (messages.isNotEmpty) {
          fieldErrors[entry.key] = messages;
          topMessage ??= messages.first;
        }
      } else if (value is String && value.trim().isNotEmpty) {
        fieldErrors[entry.key] = [value.trim()];
        topMessage ??= value.trim();
      }
    }

    return SaveBiteAuthException(
      topMessage ?? fallbackMessage,
      fieldErrors: fieldErrors,
      statusCode: response.statusCode,
    );
  }

  int? _parseInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }

  @override
  void dispose() {
    _httpClient.close();
    super.dispose();
  }
}
