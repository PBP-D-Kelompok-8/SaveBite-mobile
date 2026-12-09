# AI Disclosure - Modul 1: Katalog Resep Bahan Sisa

Saya, **Muhammad Ilhami Yasya (2506593891)**, menggunakan bantuan AI dalam pengembangan **Modul 1: Katalog Resep Bahan Sisa** pada proyek SaveBite, yang mencakup *web service* Django REST Framework (`/api/v1/katalog/`) di repositori `SaveBite` serta implementasi aplikasi mobile Flutter pada `lib/katalog/` dan `test/katalog/` di repositori `SaveBite-mobile`. Dokumen ini menjelaskan pembagian peran, keputusan teknis, alur kerja, contoh koreksi terhadap keterbatasan AI, serta validasi yang dijalankan.

[README utama](../../README.md)

## Pembagian peran dan lingkup bantuan

| Aspek | Kendali dan keputusan saya | Lingkup bantuan Antigravity (AI Coding Agent) |
| --- | --- | --- |
| **Arsitektur & Kontrak API** | Menentukan pemanfaatan ulang model `SavedRecipe` dan `katalog/services.py` tanpa migrasi baru, merumuskan skema JSON `snake_case`, kode status HTTP, aturan validasi, serta isolasi modul dari aplikasi lain. | Membantu menyusun kerangka awal *serializer* dan *view* DRF sesuai kontrak yang sudah ditentukan serta meninjau konsistensi skema respons. |
| **Implementasi Flutter & UI** | Menetapkan struktur lapisan (`models`, `services`, `screens`, `widgets`), keselarasan terhadap *design system* Figma, dan penggunaan pola `Provider` + `StatefulWidget`/`setState`. | Mempercepat penulisan *widget* antarmuka dan pemetaan JSON ke model Dart (`RecipeSummary`, `RecipeDetail`, `SavedRecipe`), serta membantu *refactoring* untuk menyederhanakan kode. |
| **Integrasi Autentikasi & Navigasi** | Menyelaraskan modul dengan kesepakatan kelompok (`SaveBiteSessionClient`, `LoginPage`, `LeftDrawer`) agar sesi token dan navigasi konsisten lintas lima modul. | Membantu menelusuri seluruh titik pemanggilan sesi di empat layar Katalog saat migrasi dari sesi lokal ke autentikasi global. |
| **Pengujian & Validasi** | Menetapkan skenario kasus gagal, meninjau seluruh *diff* baris per baris, menjalankan rangkaian uji lokal dan uji integrasi langsung ke Django/PWS, serta mengelola seluruh proses Git dan Pull Request secara mandiri. | Membantu menyusun kasus uji *unit* dan *widget* berbasis *mock* serta melakukan pemeriksaan silang untuk mengidentifikasi potensi *edge case*. |

## Keputusan teknis dan standar mutu

Beberapa batasan rekayasa saya tetapkan sejak awal agar modul tetap stabil, terisolasi, dan mudah dirawat bersama tim:

- **Kompatibilitas penuh dengan fitur web:** seluruh *endpoint* DRF dibangun pada file terpisah (`api_urls.py`, `api_serializers.py`, `api_views.py`, `tests_api.py`) tanpa mengubah `models.py`, `forms.py`, `services.py`, `views.py`, maupun *template* web yang sudah berjalan, serta tanpa menambah migrasi database baru.
- **Efisiensi dan idempotensi integrasi TheMealDB:** `POST /api/v1/katalog/bookmarks/` memeriksa database lokal terlebih dahulu sehingga resep yang sudah tersimpan langsung mengembalikan `200 OK` tanpa mengulang permintaan ke TheMealDB; `GET /api/v1/katalog/recipes/<meal_id>/` menyertakan `is_saved` dan `bookmark_id` agar detail resep dan status simpan cukup dimuat dalam satu permintaan.
- **Keamanan dan isolasi data pengguna:** autentikasi menggunakan `[SignedTokenAuthentication, SessionAuthentication]` dengan verifikasi CSRF untuk aksi tulis berbasis sesi, sanitasi `strip_tags` pada catatan pribadi (maksimal 500 karakter), validasi maksimal 3 bahan di serializer, serta pengembalian `404` apabila pengguna mengakses atau menghapus *bookmark* milik pengguna lain.
- **Keterbacaan dan kesederhanaan kode:** menghindari abstraksi yang tidak diperlukan (`ViewSet`, `BLoC`/`Riverpod`, maupun ketergantungan ke utilitas internal modul lain) agar struktur kode selaras dengan kesepakatan kelompok.

## Strategi prompt dan alur kerja

Saya memberikan arahan kepada AI secara bertahap dengan ruang lingkup yang terfokus dan konteks teknis yang jelas:

1. **Penyelarasan kontrak backend DRF (`/api/v1/katalog/`):** memetakan kebutuhan *endpoint* publik dan privat, memisahkan validasi ke `RecipeSearchQuerySerializer`, serta menstandarkan respons error (`400`, `401`, `404`, `405`, `503`) dan `204 No Content`.
2. **Implementasi berlapis di Flutter:** membangun berurutan dari model data, `KatalogApiService`, komponen `RecipeCard`, hingga empat layar (`KatalogPage`, `RecipeDetailPage`, `SavedRecipesPage`, `EditNotePage`) sesuai rancangan Figma.
3. **Migrasi ke autentikasi dan navigasi global tim:** menghapus implementasi sesi lokal awal dan menyambungkan seluruh alur Katalog ke `SaveBiteSessionClient`, `LoginPage`, dan `LeftDrawer` bersama.
4. **Audit kode, penyederhanaan, dan perluasan pengujian:** meninjau ulang seluruh file modul untuk memangkas kode yang berulang, menghapus metode yang tidak terpakai, serta menambahkan pengujian pada kasus batas.

Pola instruksi yang saya terapkan selama empat tahap tersebut:

- **Spesifikasi kontrak di awal:** menyertakan struktur JSON eksak, aturan validasi backend, dan kode status HTTP yang harus ditangani sebelum penulisan kode.
- **Batasan terhadap konvensi proyek:** menetapkan larangan perubahan pada modul anggota lain, larangan ketergantungan lintas modul, serta penggunaan pola `Provider` dan `StatefulWidget` standar.
- **Revisi berbasis hasil uji:** mengarahkan perbaikan dari keluaran nyata `manage.py test`, `flutter analyze`, `flutter test`, dan pengujian langsung ke server.

## Keterbatasan AI dan contoh koreksi

Selama pengembangan, sejumlah hasil bantuan AI memerlukan peninjauan ulang dan koreksi agar sesuai dengan kebutuhan modul serta standar kelompok:

| Area & Temuan | Keterbatasan yang terlihat | Koreksi dan pemeriksaan yang dilakukan |
| --- | --- | --- |
| **Backend DRF (`api_views.py`, `api_serializers.py`):** draf awal mengimpor `StrictJSONParser` dari modul `request_board`, memakai sintaks yang kurang umum di proyek (`:=`, `DictField`, *nested comprehension*), dan mencampur HTML `SearchForm` di DRF *view*. | Menimbulkan ketergantungan lintas modul, menyalahi pemisahan validasi serializer DRF, serta berisiko memicu error `400` pada `DELETE` ber-body kosong. | Melepas `StrictJSONParser` ke parser standar DRF, memindahkan seluruh validasi query ke `RecipeSearchQuerySerializer`, menyederhanakan sintaks ke loop dan serializer standar, menambahkan sanitasi `strip_tags`, serta menambahkan pengecekan database lokal sebelum memanggil TheMealDB. |
| **Encoding HTTP & Validasi Pencarian (`katalog_api_service.dart`, `katalog_page.dart`):** pembacaan body respons belum konsisten memakai UTF-8 dan validasi batas bahan di klien belum selaras dengan server. | Penggunaan `response.body` mentah berisiko merusak karakter non-ASCII pada nama atau langkah resep dari TheMealDB, sementara input berlebih baru ditolak di server. | Mengubah *decoding* ke `utf8.decode(response.bodyBytes)`, menyelaraskan validasi maksimal 3 bahan sejak di antarmuka, dan menguncinya lewat pengujian di `test/katalog/katalog_api_service_test.dart`. |
| **Duplikasi Autentikasi (`katalog_session.dart`, `katalog_login_dialog.dart`):** iterasi awal membuat mekanisme sesi dan dialog login sendiri yang terpisah dari autentikasi kelompok. | Status login di modul Katalog tidak tersinkronisasi dengan modul lain dan menyimpang dari alur `LeftDrawer` tim. | Menghapus kedua file lokal tersebut, memigrasikan `KatalogApiService` ke `SaveBiteSessionClient` bersama, menggunakan `LoginPage` global melalui `ensureLoggedIn(context)`, serta menyeragamkan `AppBar` dan `LeftDrawer` di seluruh layar Katalog. |
| **Pengelolaan *State* & Kode Tidak Terpakai (4 layar Katalog & model):** layar sempat menyimpan `_resolveSessionClient()`, `_ownedSessionClient`, serta `addListener`/`removeListener` manual, sementara model menyimpan `toJson`/`copyWith` yang tidak dipakai. | Kode menjadi panjang, repetitif, rawan kebocoran *listener*, dan mengurangi keterbacaan kode. | Melakukan *refactoring* untuk memangkas ratusan baris kode berlebih pada `KatalogPage`, `RecipeDetailPage`, `SavedRecipesPage`, dan `EditNotePage` agar langsung memakai `context.read`/`context.watch<SaveBiteSessionClient>()`, menyatukan format subjudul di `buildRecipeSubtitle`, menghapus metode model yang tidak terpakai, serta membersihkan `.gitkeep` sisa. |
| **Kasus Batas (*Edge Case*) Sesi & UI:** penghapusan *bookmark* (`204 No Content`), sesi kedaluwarsa (`401`), perubahan status login pada detail resep, serta pencarian kosong. | Fokus bawaan AI condong ke alur sukses sehingga body kosong dapat memicu error `jsonDecode` dan daftar *bookmark* lama masih tertinggal saat sesi habis. | Memastikan `deleteBookmark` menangani body kosong `204` tanpa parsing JSON, mengosongkan `_bookmarks` saat `401` dan sebelum login ulang di `SavedRecipesPage`, menyinkronkan tombol simpan di `RecipeDetailPage` terhadap status sesi, mereset tampilan awal beserta `FocusScope.of(context).unfocus()` saat pencarian kosong, lalu menambahkan kasus uji di `test/katalog/katalog_widgets_test.dart`. |

## Validasi dan tanggung jawab

Seluruh perubahan pada Modul 1 diverifikasi melalui pemeriksaan statis, pengujian otomatis, dan pengujian integrasi langsung:

- **Backend Django (`SaveBite`):** `manage.py check` (0 isu) dan `manage.py test katalog --verbosity 2` dengan **45/45 tes lulus** (25 tes web dan 20 tes API DRF meliputi autentikasi token, sesi + CSRF, isolasi pemilik, sanitasi HTML, `405 Method Not Allowed`, serta respons `204`/`400`/`401`/`404`/`503`).
- **Aplikasi Mobile Flutter (`SaveBite-mobile`):** `dart format --output=none --set-exit-if-changed lib/katalog test/katalog`, `flutter analyze --no-pub lib/katalog test/katalog` (*No issues found!*), `flutter test --no-pub test/katalog` (**21/21 tes unit dan widget lulus**), serta pengujian penuh `flutter test --no-pub` (**158/158 tes lulus**).
- **Pengujian Integrasi Nyata:** karena pengujian otomatis memakai *mock* HTTP, alur pencarian resep ke TheMealDB, penyimpanan *bookmark*, pengubahan catatan, penghapusan *bookmark*, serta sinkronisasi autentikasi token tetap diverifikasi langsung terhadap backend Django/PWS.

Saya bertanggung jawab penuh atas pemahaman kode, keputusan desain, hasil pengujian, serta isi dokumentasi yang saya serahkan.
