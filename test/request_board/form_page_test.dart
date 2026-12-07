import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savebite_mobile/request_board/models/food_request.dart';
import 'package:savebite_mobile/request_board/screens/request_form_page.dart';

Widget _buildFormTestApp({
  required Widget child,
  Size size = const Size(420, 900),
}) {
  return MaterialApp(
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
      useMaterial3: true,
    ),
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: child,
    ),
  );
}

void main() {
  testWidgets('Step 1 validation blocks advancing to Step 2', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _buildFormTestApp(child: const RequestFormPage()),
    );
    await tester.pumpAndSettle();

    // Tekan Lanjut tanpa mengisi field wajib.
    await tester.tap(find.text('Lanjut').first);
    await tester.pumpAndSettle();

    expect(find.text('Judul permintaan wajib diisi.'), findsOneWidget);
    expect(find.text('Nama bahan makanan wajib diisi.'), findsOneWidget);
    expect(find.text('Jumlah wajib diisi.'), findsOneWidget);
    expect(find.text('Pilih satuan bahan makanan.'), findsOneWidget);

    // Tetap di Langkah 1 (currentStep == 0).
    expect(tester.widget<Stepper>(find.byType(Stepper)).currentStep, 0);
  });

  testWidgets('Quantity validator rejects invalid decimals and out-of-range', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _buildFormTestApp(child: const RequestFormPage()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Judul Permintaan *'),
      'Butuh Beras',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Bahan Makanan *'),
      'Beras',
    );

    // Lebih dari 2 angka desimal.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Jumlah *'),
      '1.234',
    );
    await tester.tap(find.text('Lanjut').first);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Gunakan angka valid dengan maksimal 2 angka desimal (mis. 2.50).',
      ),
      findsOneWidget,
    );

    // Di bawah 0.01.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Jumlah *'),
      '0.00',
    );
    await tester.tap(find.text('Lanjut').first);
    await tester.pumpAndSettle();
    expect(
      find.text('Jumlah harus antara 0.01 dan 999999.99.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'Valid Step 1 advances to Step 2 and empty expires_at omits key in payload',
    (WidgetTester tester) async {
      FoodRequestCreatePayload? capturedPayload;

      await tester.pumpWidget(
        _buildFormTestApp(
          child: RequestFormPage(
            onSubmit: (payload) async {
              capturedPayload = payload;
              return null;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Judul Permintaan *'),
        'Butuh Minyak Goreng',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Bahan Makanan *'),
        'Minyak Sawit',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah *'),
        '2.5',
      );

      // Pilih satuan dari dropdown.
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('liter').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lanjut').first);
      await tester.pumpAndSettle();

      // Sudah masuk Langkah 2 & ringkasan terlihat.
      expect(find.text('Ringkasan Permintaan'), findsOneWidget);

      final submitBtn = find.text('Simpan Permintaan');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(capturedPayload, isNotNull);
      final json = capturedPayload!.toJson();
      expect(json['title'], 'Butuh Minyak Goreng');
      expect(json['food_item'], 'Minyak Sawit');
      expect(json['quantity'], '2.50');
      expect(json['unit'], 'liter');
      expect(json['location'], '');
      expect(json['description'], '');
      expect(json.containsKey('expires_at'), isFalse);
    },
  );

  testWidgets(
    'Server field validation errors render directly below related inputs',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildFormTestApp(
          child: RequestFormPage(
            onSubmit: (_) async => throw const RequestFormValidationException(
              fieldErrors: {
                'quantity': 'Jumlah melebihi batas server.',
                'expires_at': 'Tenggat waktu tidak valid.',
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Judul Permintaan *'),
        'Butuh Telur',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Bahan Makanan *'),
        'Telur Ayam',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah *'),
        '10',
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('butir').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lanjut').first);
      await tester.pumpAndSettle();

      final submitBtn = find.text('Simpan Permintaan');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Karena ada error di Langkah 1 (quantity), Stepper kembali ke Langkah 1
      // dan menampilkan pesan error server di bawah field terkait.
      expect(find.text('Jumlah melebihi batas server.'), findsOneWidget);
    },
  );

  testWidgets(
    'Title validator counts grapheme clusters (accepts 61 emojis, rejects 121)',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildFormTestApp(child: const RequestFormPage()),
      );
      await tester.pumpAndSettle();

      final titleFinder =
          find.widgetWithText(TextFormField, 'Judul Permintaan *');

      // 61 emoji apel = 122 UTF-16 code units, tetapi hanya 61 karakter.
      await tester.enterText(titleFinder, '🍎' * 61);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Bahan Makanan *'),
        'Apel Merah',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah *'),
        '2',
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('kg').last);
      await tester.pumpAndSettle();

      final nextBtn = find.text('Lanjut').first;
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Judul maksimal 120 karakter.'), findsNothing);
      expect(tester.widget<Stepper>(find.byType(Stepper)).currentStep, 1);

      // Kembali ke Langkah 1 dan uji 121 emoji langsung pada controller
      // agar melewati formatter maxLength dan menguji validator karakter.
      final backBtn = find.text('Kembali').last;
      await tester.ensureVisible(backBtn);
      await tester.tap(backBtn);
      await tester.pumpAndSettle();

      final titleField = tester.widget<TextFormField>(titleFinder);
      titleField.controller!.text = '🍎' * 121;
      await tester.pump();

      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Judul maksimal 120 karakter.'), findsOneWidget);
      expect(tester.widget<Stepper>(find.byType(Stepper)).currentStep, 0);
    },
  );

  testWidgets(
    'SummaryCard updates reactively when location text changes in Step 2',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildFormTestApp(child: const RequestFormPage()),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Judul Permintaan *'),
        'Butuh Sayur Segar',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Bahan Makanan *'),
        'Bayam',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah *'),
        '4',
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ikat').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lanjut').first);
      await tester.pumpAndSettle();

      expect(find.text('Belum ditentukan'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Lokasi (Opsional)'),
        'Tebet, Jakarta Selatan',
      );
      await tester.pump();

      expect(find.text('Belum ditentukan'), findsNothing);
      expect(find.text('Tebet, Jakarta Selatan'), findsNWidgets(2));
    },
  );

  testWidgets(
    'PopScope prompts discard confirmation when form is dirty and pops on confirm',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const RequestFormPage(),
                      ),
                    );
                  },
                  child: const Text('Buka Form'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Judul Permintaan *'),
        'Draf Belum Disimpan',
      );
      await tester.pump();

      final cancelBtn = find.text('Batal').first;
      await tester.ensureVisible(cancelBtn);
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();

      expect(find.text('Buang Draf Permintaan?'), findsOneWidget);

      // Pilih Lanjut Mengisi -> tetap di halaman form.
      await tester.tap(find.text('Lanjut Mengisi'));
      await tester.pumpAndSettle();
      expect(find.text('Buat Permintaan Bantuan Makanan'), findsOneWidget);

      // Tekan Batal lagi lalu konfirmasi Buang Draf -> kembali ke layar asal.
      await tester.ensureVisible(cancelBtn);
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buang Draf'));
      await tester.pumpAndSettle();

      expect(find.text('Buka Form'), findsOneWidget);
    },
  );
}
