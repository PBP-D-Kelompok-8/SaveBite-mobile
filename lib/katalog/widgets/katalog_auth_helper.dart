import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/auth/screens/login_page.dart';
import 'package:savebite_mobile/auth/session_client.dart';

/// Mengambil [SaveBiteSessionClient] global dari [Provider] jika tersedia.
SaveBiteSessionClient? findGlobalSessionClient(BuildContext context) {
  try {
    return context.read<SaveBiteSessionClient>();
  } on ProviderNotFoundException {
    return null;
  }
}

/// Membuka halaman login global dan mengembalikan `true` jika pengguna login.
Future<bool> openGlobalLoginPage(
  BuildContext context,
  SaveBiteSessionClient sessionClient,
) async {
  final hasMatchingProvider = identical(
    findGlobalSessionClient(context),
    sessionClient,
  );
  final result = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => hasMatchingProvider
          ? const LoginPage()
          : ChangeNotifierProvider<SaveBiteSessionClient>.value(
              value: sessionClient,
              child: const LoginPage(),
            ),
    ),
  );
  return result == true || sessionClient.isAuthenticated;
}
