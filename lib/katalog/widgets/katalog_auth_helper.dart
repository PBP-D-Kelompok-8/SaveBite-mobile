import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/auth/screens/login_page.dart';
import 'package:savebite_mobile/auth/session_client.dart';

/// Memastikan pengguna sudah login; jika belum, buka halaman login global.
Future<bool> ensureLoggedIn(BuildContext context) async {
  final session = context.read<SaveBiteSessionClient>();
  if (session.isAuthenticated) {
    return true;
  }
  await Navigator.of(context)
      .push<bool>(MaterialPageRoute(builder: (_) => const LoginPage()));
  return session.isAuthenticated;
}
