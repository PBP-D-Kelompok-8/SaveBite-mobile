import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:savebite_mobile/auth/screens/login_page.dart';
import 'package:savebite_mobile/request_board/data/dummy_requests.dart';
import 'package:savebite_mobile/request_board/models/food_request.dart';
import 'package:savebite_mobile/request_board/providers/request_board_provider.dart';
import 'package:savebite_mobile/request_board/screens/request_board_page.dart';
import 'package:savebite_mobile/request_board/services/request_board_service.dart';
import 'package:savebite_mobile/request_board/services/session_client.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

RequestBoardService _createInMemoryService({int? currentUserId = 1}) {
  final store = List<FoodRequest>.from(dummyFoodRequests);
  var nextId = 1000;

  final sessionClient = SaveBiteSessionClient(
    baseUrl: 'https://example.test',
    httpClient: MockClient((request) async {
      final path = request.url.path;

      if (request.method == 'GET' && path == '/api/v1/requests/') {
        final params = request.url.queryParameters;
        final q = (params['q'] ?? '').trim().toLowerCase();
        final status = params['status'];
        final mine = params['mine'] == 'true';
        final sort = params['sort'] ?? 'newest';

        final filtered = store.where((item) {
          if (mine && currentUserId != null && item.owner.id != currentUserId) {
            return false;
          }
          if (status != null &&
              status.isNotEmpty &&
              item.effectiveStatus != status) {
            return false;
          }
          if (q.isNotEmpty) {
            final matches =
                item.title.toLowerCase().contains(q) ||
                item.foodItem.toLowerCase().contains(q) ||
                item.location.toLowerCase().contains(q);
            if (!matches) return false;
          }
          return true;
        }).toList();

        filtered.sort(
          (a, b) => sort == 'oldest'
              ? a.createdAt.compareTo(b.createdAt)
              : b.createdAt.compareTo(a.createdAt),
        );

        return http.Response(
          jsonEncode({
            'count': filtered.length,
            'page': 1,
            'page_size': 20,
            'total_pages': 1,
            'results': filtered.map((e) => e.toCacheJson()).toList(),
          }),
          200,
        );
      }

      if (request.method == 'POST' && path == '/api/v1/requests/') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final now = DateTime.now().toUtc();
        final created = FoodRequest(
          id: nextId++,
          owner: RequestOwner(
            id: currentUserId ?? 1,
            displayName: 'Dapur Komunitas Menteng',
          ),
          title: body['title'] as String,
          foodItem: body['food_item'] as String,
          quantity: body['quantity'].toString(),
          unit: body['unit'] as String,
          description: body['description'] as String? ?? '',
          location: body['location'] as String? ?? '',
          status: 'pending',
          effectiveStatus: 'pending',
          expiresAt: body['expires_at'] != null
              ? DateTime.parse(body['expires_at'] as String)
              : now.add(const Duration(hours: 24)),
          offerCount: 0,
          hasOffered: false,
          selectedOfferId: null,
          createdAt: now,
          updatedAt: now,
        );
        store.insert(0, created);
        return http.Response(jsonEncode(created.toCacheJson()), 201);
      }

      final detailMatch = RegExp(r'^/api/v1/requests/(\d+)/$').firstMatch(path);
      if (detailMatch != null) {
        final id = int.parse(detailMatch.group(1)!);
        if (request.method == 'GET') {
          final item = store.firstWhere((e) => e.id == id);
          return http.Response(jsonEncode(item.toCacheJson()), 200);
        }
        if (request.method == 'DELETE') {
          store.removeWhere((e) => e.id == id);
          return http.Response('', 204);
        }
      }

      final offersMatch = RegExp(r'^/api/v1/requests/(\d+)/offers/$')
          .firstMatch(path);
      if (offersMatch != null && request.method == 'GET') {
        final id = int.parse(offersMatch.group(1)!);
        final offers = getDummyOffersForRequest(id);
        return http.Response(
          jsonEncode({
            'count': offers.length,
            'page': 1,
            'page_size': 20,
            'total_pages': 1,
            'results': offers
                .map(
                  (o) => {
                    'id': o.id,
                    'request_id': o.requestId,
                    'offered_by': o.offeredBy.toJson(),
                    'created_at': o.createdAt.toUtc().toIso8601String(),
                    'is_selected': o.isSelected,
                  },
                )
                .toList(),
          }),
          200,
        );
      }

      return http.Response(jsonEncode({'detail': 'Not found.'}), 404);
    }),
  );

  if (currentUserId != null) {
    sessionClient.setSession(
      sessionId: 'test-session',
      csrfToken: 'test-csrf',
      userId: currentUserId,
      username: 'Dapur Komunitas Menteng',
    );
  }

  return RequestBoardService(sessionClient: sessionClient);
}

Widget _buildTestApp({
  Size size = const Size(360, 800),
  int? currentUserId = 1,
}) {
  SharedPreferences.setMockInitialValues({});
  final service = _createInMemoryService(currentUserId: currentUserId);
  final provider = RequestBoardProvider(service: service);

  return MaterialApp(
    theme: SaveBiteTheme.build(),
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: RequestBoardPage(provider: provider),
    ),
  );
}

void main() {
  testWidgets('Mobile layout (< 600px) uses SliverList without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp(size: const Size(360, 800)));
    await tester.pumpAndSettle();

    expect(find.byType(SliverList), findsOneWidget);
    expect(find.byType(SliverGrid), findsNothing);
    expect(find.text('Butuh Beras Putih untuk Dapur Umum'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tablet layout (>= 600px) uses 2-column grid without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp(size: const Size(800, 1000)));
    await tester.pumpAndSettle();

    expect(find.byType(SliverGrid), findsOneWidget);
    expect(find.byType(ListView), findsNothing);
    expect(find.text('Butuh Beras Putih untuk Dapur Umum'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Filter bottom sheet applies search query and clears via Reset', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp(size: const Size(400, 900)));
    await tester.pumpAndSettle();

    expect(find.text('Semua status · Terbaru'), findsOneWidget);
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();

    expect(find.text('Filter permintaan'), findsOneWidget);
    final searchField = find.byType(TextField);
    expect(searchField, findsOneWidget);

    await tester.enterText(searchField, 'Beras');
    await tester.pump();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    expect(find.text('Semua status · Terbaru · "Beras"'), findsOneWidget);
    expect(find.text('Butuh Beras Putih untuk Dapur Umum'), findsOneWidget);
    expect(find.text('Telur Ayam Segar untuk Sarapan Anak'), findsNothing);

    // Buka kembali sheet dan tekan Reset untuk mengembalikan daftar penuh.
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();

    expect(find.text('Semua status · Terbaru'), findsOneWidget);
    expect(find.text('Telur Ayam Segar untuk Sarapan Anak'), findsOneWidget);
  });

  testWidgets('Status dropdown, Permintaan Saya, and empty state reset work', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp(size: const Size(400, 900)));
    await tester.pumpAndSettle();

    // Filter status "Kedaluwarsa" melalui Modal Bottom Sheet Filter.
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semua status').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kedaluwarsa').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    expect(find.text('Kedaluwarsa · Terbaru'), findsOneWidget);
    expect(find.text('Susu UHT Kemasan untuk Balita'), findsOneWidget);
    expect(find.text('Butuh Beras Putih untuk Dapur Umum'), findsNothing);

    // Toggle "Permintaan Saya" (hanya request milik dummyCurrentUserId = 1).
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Permintaan Saya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    expect(find.text('Susu UHT Kemasan untuk Balita'), findsNothing);
    expect(find.text('Roti Tawar Gandum untuk Snack Pagi'), findsOneWidget);

    // Pencarian tanpa hasil menampilkan empty state + tombol Reset Filter.
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'TidakAdaItemIni');
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada permintaan yang cocok'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Reset Filter'));
    await tester.pumpAndSettle();

    expect(find.text('Semua status · Terbaru'), findsOneWidget);
    expect(find.text('Butuh Beras Putih untuk Dapur Umum'), findsOneWidget);
  });

  testWidgets('Guest mode disables Permintaan Saya filter chip', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _buildTestApp(size: const Size(400, 900), currentUserId: null),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();

    final chip = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, 'Permintaan Saya'),
    );
    expect(chip.onSelected, isNull);
  });

  testWidgets('Tapping RequestCard opens RequestDetailPage and syncs delete', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp(size: const Size(400, 900)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Butuh Beras Putih untuk Dapur Umum'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Permintaan'), findsOneWidget);

    final deleteBtn = find.widgetWithText(FilledButton, 'Hapus');
    await tester.ensureVisible(deleteBtn);
    await tester.tap(deleteBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus').last);
    await tester.pumpAndSettle();

    expect(find.text('Food Rescue Request Board'), findsOneWidget);
    expect(find.text('Butuh Beras Putih untuk Dapur Umum'), findsNothing);
  });

  testWidgets(
    'Tapping Buat Permintaan CTA opens RequestFormPage and adds created request',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp(size: const Size(400, 900)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buat Permintaan'));
      await tester.pumpAndSettle();

      expect(find.text('Buat Permintaan Baru'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Judul Permintaan *'),
        'Butuh Gula Pasir',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Bahan Makanan *'),
        'Gula Pasir',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah *'),
        '3',
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('kg').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lanjut').first);
      await tester.pumpAndSettle();

      final submitBtn = find.text('Simpan Permintaan');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Food Rescue Request Board'), findsOneWidget);
      expect(find.text('Butuh Gula Pasir'), findsOneWidget);
    },
  );

  testWidgets('Offline fallback shows cached items and offline banner', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      RequestBoardProvider.publicPage1CacheKey: jsonEncode([
        FoodRequest(
          id: 501,
          owner: const RequestOwner(id: 2, displayName: 'Warga Tebet'),
          title: 'Cached Offline Request',
          foodItem: 'Wortel',
          quantity: '1.00',
          unit: 'kg',
          description: '',
          location: 'Tebet',
          status: 'pending',
          effectiveStatus: 'pending',
          offerCount: 0,
          hasOffered: false,
          createdAt: DateTime.utc(2026, 11, 20),
          updatedAt: DateTime.utc(2026, 11, 20),
        ).toCacheJson(),
      ]),
    });

    final sessionClient = SaveBiteSessionClient(
      baseUrl: 'https://example.test',
      httpClient: MockClient((_) async {
        throw http.ClientException('Offline');
      }),
    );
    final provider = RequestBoardProvider(
      service: RequestBoardService(sessionClient: sessionClient),
    );

    await tester.pumpWidget(
      MaterialApp(home: RequestBoardPage(provider: provider)),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Mode Offline — menampilkan data terakhir tersimpan'),
      findsOneWidget,
    );
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(find.text('Cached Offline Request'), findsOneWidget);
  });

  testWidgets(
    'Empty state Reset Filter resets filter sheet state and toolbar summary',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final service = _createInMemoryService(currentUserId: 99);
      final provider = RequestBoardProvider(service: service);

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(400, 900)),
            child: RequestBoardPage(provider: provider),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Aktifkan filter "Permintaan Saya" sehingga daftar kosong namun board.query tetap ''.
      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Permintaan Saya'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(find.text('Tidak ada permintaan yang cocok'), findsOneWidget);
      expect(provider.query, isEmpty);

      final resetBtn = find.widgetWithText(OutlinedButton, 'Reset Filter');
      await tester.ensureVisible(resetBtn);
      await tester.tap(resetBtn);
      await tester.pumpAndSettle();

      expect(provider.query, isEmpty);
      expect(provider.mineOnly, isFalse);
      expect(find.text('Semua status · Terbaru'), findsOneWidget);
      expect(find.text('Telur Ayam Segar untuk Sarapan Anak'), findsOneWidget);

      // Pastikan sheet yang dibuka ulang juga sudah kembali bersih.
      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, isEmpty);
      final chip = tester.widget<FilterChip>(
        find.widgetWithText(FilterChip, 'Permintaan Saya'),
      );
      expect(chip.selected, isFalse);
    },
  );

  testWidgets(
    'Creating a pending request does not insert it into active fulfilled filter',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp(size: const Size(400, 900)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Semua status').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terpenuhi').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buat Permintaan'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Judul Permintaan *'),
        'Permintaan Pending Baru',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Bahan Makanan *'),
        'Minyak Goreng',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah *'),
        '2',
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('liter').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lanjut').first);
      await tester.pumpAndSettle();

      final submitBtn = find.text('Simpan Permintaan');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Food Rescue Request Board'), findsOneWidget);
      expect(find.text('Permintaan Pending Baru'), findsNothing);
    },
  );

  testWidgets(
    'Returning from detail after refresh syncs updated title back to board',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final initialItem = FoodRequest(
        id: 701,
        owner: const RequestOwner(id: 2, displayName: 'Warga Tebet'),
        title: 'Judul Awal Board',
        foodItem: 'Beras',
        quantity: '2.00',
        unit: 'kg',
        description: 'Deskripsi awal',
        location: 'Tebet',
        status: 'pending',
        effectiveStatus: 'pending',
        offerCount: 0,
        hasOffered: false,
        createdAt: DateTime.utc(2026, 11, 20),
        updatedAt: DateTime.utc(2026, 11, 20),
      );
      final refreshedItem = FoodRequest(
        id: 701,
        owner: initialItem.owner,
        title: 'Judul Terbaru Setelah Refresh',
        foodItem: initialItem.foodItem,
        quantity: initialItem.quantity,
        unit: initialItem.unit,
        description: initialItem.description,
        location: initialItem.location,
        status: initialItem.status,
        effectiveStatus: initialItem.effectiveStatus,
        offerCount: initialItem.offerCount,
        hasOffered: initialItem.hasOffered,
        createdAt: initialItem.createdAt,
        updatedAt: DateTime.utc(2026, 11, 21),
      );

      final sessionClient = SaveBiteSessionClient(
        baseUrl: 'https://example.test',
        httpClient: MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/requests/') {
            return http.Response(
              jsonEncode({
                'count': 1,
                'page': 1,
                'page_size': 20,
                'total_pages': 1,
                'results': [initialItem.toCacheJson()],
              }),
              200,
            );
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/requests/701/') {
            return http.Response(jsonEncode(refreshedItem.toCacheJson()), 200);
          }
          return http.Response(jsonEncode({'detail': 'Not found.'}), 404);
        }),
      );
      sessionClient.setSession(
        sessionId: 'sess-1',
        csrfToken: 'csrf-1',
        userId: 1,
        username: 'user1',
      );
      final provider = RequestBoardProvider(
        service: RequestBoardService(sessionClient: sessionClient),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(400, 900)),
            child: RequestBoardPage(provider: provider),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Judul Awal Board'), findsOneWidget);

      await tester.tap(find.text('Judul Awal Board'));
      await tester.pumpAndSettle();
      expect(find.text('Judul Terbaru Setelah Refresh'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Food Rescue Request Board'), findsOneWidget);
      expect(find.text('Judul Terbaru Setelah Refresh'), findsOneWidget);
      expect(find.text('Judul Awal Board'), findsNothing);
    },
  );

  testWidgets(
    'Failed refresh keeps existing list visible and shows error banner with retry',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      var failRefresh = false;
      var currentTitle = 'Permintaan Awal Tersedia';

      final sessionClient = SaveBiteSessionClient(
        baseUrl: 'https://example.test',
        httpClient: MockClient((request) async {
          if (failRefresh) {
            return http.Response(
              jsonEncode({'detail': 'Server sedang sibuk.'}),
              503,
            );
          }
          return http.Response(
            jsonEncode({
              'count': 1,
              'page': 1,
              'page_size': 20,
              'total_pages': 1,
              'results': [
                FoodRequest(
                  id: 801,
                  owner: const RequestOwner(id: 2, displayName: 'Warga Tebet'),
                  title: currentTitle,
                  foodItem: 'Beras',
                  quantity: '2.00',
                  unit: 'kg',
                  description: '',
                  location: 'Tebet',
                  status: 'pending',
                  effectiveStatus: 'pending',
                  offerCount: 0,
                  hasOffered: false,
                  createdAt: DateTime.utc(2026, 11, 20),
                  updatedAt: DateTime.utc(2026, 11, 20),
                ).toCacheJson(),
              ],
            }),
            200,
          );
        }),
      );

      final provider = RequestBoardProvider(
        service: RequestBoardService(sessionClient: sessionClient),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(400, 900)),
            child: RequestBoardPage(provider: provider),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Permintaan Awal Tersedia'), findsOneWidget);

      failRefresh = true;
      await provider.refresh();
      await tester.pumpAndSettle();

      expect(find.text('Permintaan Awal Tersedia'), findsOneWidget);
      expect(find.text('Server sedang sibuk.'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Coba Lagi'), findsOneWidget);

      failRefresh = false;
      currentTitle = 'Permintaan Setelah Coba Lagi';
      await tester.tap(find.widgetWithText(TextButton, 'Coba Lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Server sedang sibuk.'), findsNothing);
      expect(find.text('Permintaan Setelah Coba Lagi'), findsOneWidget);
    },
  );

  testWidgets(
    'Adaptive textScale (1.5x) renders without overflow on 320px and falls back to SliverList on 600px',
    (WidgetTester tester) async {
      for (final width in [320.0, 600.0]) {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        SharedPreferences.setMockInitialValues({});
        final service = _createInMemoryService(currentUserId: 1);
        final provider = RequestBoardProvider(service: service);

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 900),
                textScaler: const TextScaler.linear(1.5),
              ),
              child: RequestBoardPage(provider: provider),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SliverList), findsOneWidget);
        expect(find.byType(SliverGrid), findsNothing);
        expect(find.text('Butuh Beras Putih untuk Dapur Umum'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('Guest CTA button triggers onNavigateToLogin callback', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final service = _createInMemoryService(currentUserId: null);
    final provider = RequestBoardProvider(service: service);
    var loginCalls = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(375, 812)),
          child: RequestBoardPage(
            provider: provider,
            onNavigateToLogin: () => loginCalls++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final guestCta = find.text('Masuk untuk Buat Permintaan');
    expect(guestCta, findsOneWidget);
    await tester.tap(guestCta);
    await tester.pumpAndSettle();

    expect(loginCalls, 1);
  });

  testWidgets(
    'Guest CTA opens global LoginPage fallback when onNavigateToLogin is null',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestApp(size: const Size(375, 812), currentUserId: null),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Masuk untuk Buat Permintaan'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Guest mode renders without overflow on 320px at 1.5x textScale',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final service = _createInMemoryService(currentUserId: null);
      final provider = RequestBoardProvider(service: service);

      await tester.pumpWidget(
        MaterialApp(
          theme: SaveBiteTheme.build(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 812),
              textScaler: TextScaler.linear(1.5),
            ),
            child: RequestBoardPage(provider: provider),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Masuk untuk Buat Permintaan'), findsOneWidget);
      expect(find.text('Butuh Beras Putih untuk Dapur Umum'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Filter sheet close button discards unapplied edits and sort Terlama applies',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp(size: const Size(400, 900)));
      await tester.pumpAndSettle();

      // Buka filter, ketik query lalu tutup dengan tombol X -> tidak diterapkan.
      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Beras');
      await tester.tap(find.byTooltip('Tutup filter'));
      await tester.pumpAndSettle();

      expect(find.text('Semua status · Terbaru'), findsOneWidget);
      expect(find.text('Telur Ayam Segar untuk Sarapan Anak'), findsOneWidget);

      // Buka lagi dan ubah urutan ke Terlama -> ringkasan diperbarui.
      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terbaru').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terlama').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(find.text('Semua status · Terlama'), findsOneWidget);
    },
  );

  testWidgets(
    'Header and filter bar scroll away cleanly instead of staying sticky',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp(size: const Size(375, 700)));
      await tester.pumpAndSettle();

      expect(find.text('Food Rescue Request Board'), findsOneWidget);
      expect(find.text('Semua status · Terbaru'), findsOneWidget);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pumpAndSettle();

      expect(find.text('Food Rescue Request Board'), findsNothing);
      expect(find.text('Semua status · Terbaru'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
