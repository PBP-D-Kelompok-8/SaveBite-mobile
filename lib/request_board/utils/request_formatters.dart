/// Memformat [DateTime] ke waktu lokal dengan pola `dd/MM/yyyy HH:mm`.
String formatRequestDateTime(DateTime dt) {
  final local = dt.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  final year = local.year.toString();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$day/$month/$year $hour:$minute';
}

/// Memformat tenggat waktu permintaan, atau `'Tanpa tenggat'` bila `null`.
String formatRequestExpiresAt(DateTime? expiresAt) {
  if (expiresAt == null) return 'Tanpa tenggat';
  return formatRequestDateTime(expiresAt);
}

/// Menghapus nol desimal berlebih pada string kuantitas (mis. `'2.00'` → `'2'`,
/// `'2.50'` → `'2.5'`). Mengembalikan [raw] apa adanya bila bukan angka valid.
String formatRequestQuantity(String raw) {
  final parsed = double.tryParse(raw);
  if (parsed == null) return raw;
  if (parsed == parsed.roundToDouble()) {
    return parsed.toInt().toString();
  }
  return parsed.toString().replaceFirst(RegExp(r'\.?0+$'), '');
}
