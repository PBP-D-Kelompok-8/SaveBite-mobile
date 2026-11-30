import 'package:flutter/foundation.dart';

/// Penyimpan token autentikasi sementara untuk modul Katalog.
class KatalogSession extends ChangeNotifier {
  String? _token;
  String? _username;

  String? get token => _token;
  String? get username => _username;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty;

  /// Menyimpan token dan username setelah login berhasil.
  void setSession({required String token, required String username}) {
    _token = token;
    _username = username;
    notifyListeners();
  }

  /// Menghapus sesi aktif saat logout atau ketika token tidak lagi valid (401).
  void clear() {
    if (_token == null && _username == null) {
      return;
    }
    _token = null;
    _username = null;
    notifyListeners();
  }
}

/// Instance sesi default yang dipakai bersama oleh layar-layar modul Katalog.
final KatalogSession katalogSession = KatalogSession();
