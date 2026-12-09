[![CI](https://github.com/PBP-D-Kelompok-8/SaveBite-mobile/actions/workflows/main.yaml/badge.svg)](https://github.com/PBP-D-Kelompok-8/SaveBite-mobile/actions/workflows/main.yaml)
# 🍲 SaveBite: Food Waste Management

Aplikasi mobile (Flutter) penanggulangan pemborosan makanan (*food waste*) yang terintegrasi dengan situs web Django SaveBite di PWS melalui web service Django REST Framework. Dibuat untuk mata kuliah Pemrograman Berbasis Platform (PBP), Kelas D, Kelompok 8, sebagai Proyek Akhir Semester.

## 🔗 Tautan Penting

- **Desain UI/UX (Figma, view-only):** [Desain UI seluruh modul dan design system](https://www.figma.com/design/Qz00q3qJVwqCvgUgkwAJ8A/Design-System)
- **Tautan Rilis APK:** [Unduh SaveBite APK Terbaru (GitHub Releases)](https://github.com/PBP-D-Kelompok-8/SaveBite-mobile/releases/latest)
- **Deployment situs web (PWS):** [reshandy-taftazani-savebite.pws.cs.ui.ac.id](https://reshandy-taftazani-savebite.pws.cs.ui.ac.id)

## 👥 Anggota Kelompok & Pembagian Modul

Kelas / Kelompok: PBP D / Kelompok 8

| Nama | NPM | Modul yang Dikerjakan |
| ----- | ----- | ----- |
| Muhammad Ilhami Yasya | 2506593891 | Modul 1: Katalog Resep Bahan Sisa *(Integrasi TheMealDB)* |
| Mutia Muthmainnah | 2506625230 | Modul 2: Food Rescue Planner *(Manajemen Rencana Penyelamatan)* |
| Silvia Lalita Damayanti | 2506621863 | Modul 3: Resep Komunitas *(Platform Berbagi Resep Sisa)* |
| Reshandy Taftazani Aulya | 2506547651 | Modul 4: Food Rescue Request Board *(Papan Permintaan Bahan)* |
| Georgius Satria Adibrata | 2506589976 | Modul 5: Jurnal Jejak Makanan *(Pencatatan Riwayat & Analitik)* |

## 📖 Deskripsi Aplikasi & Manfaat bagi Masyarakat

Pemborosan makanan (*food waste*) merupakan salah satu isu lingkungan dan finansial terbesar saat ini. Banyak bahan makanan yang sebenarnya masih layak konsumsi namun terbuang sia-sia karena kurangnya perencanaan atau ide pengelolaannya.

SaveBite hadir sebagai solusi interaktif berbasis *mobile* untuk menanggulangi masalah tersebut. Aplikasi ini membantu pengguna memaksimalkan pemanfaatan bahan makanan melalui fitur rencana penyelamatan makanan, pencarian resep darurat berbahan sisa, hingga ruang komunitas untuk saling berbagi resep dan sisa bahan makanan. Dengan mencatat jejak makanan secara konsisten, SaveBite bertujuan membangun kebiasaan konsumsi yang lebih bijak dan berkelanjutan.

## 🎯 Target Pengguna & Peran Pengguna (User Roles)

### Target Pengguna

- **Anak Kost & Mahasiswa:** Individu dengan bahan makanan terbatas yang sering kebingungan mengolah sisa bahan di kulkas.
- **Rumah Tangga / Pemula Masak:** Individu yang ingin menghemat pengeluaran belanja harian dan mengurangi limbah organik rumah tangga.

### Peran Pengguna

- **Pengunjung Umum (Guest / Unauthenticated):**
  - Dapat menelusuri katalog resep publik.
  - Dapat melihat posting board tawaran/permintaan makanan komunitas.
  - *Tidak dapat* membuat atau mengubah data, maupun mengelola data pribadi.
- **Pengguna Terdaftar (Authenticated User):**
  - Menyimpan resep favorit (*bookmark*) dan menambahkan catatan pribadi.
  - Membuat dan mengelola *rescue plan* untuk bahan makanan miliknya.
  - Membagikan resep kreasi sendiri ke komunitas.
  - Membuat atau merespons permintaan bahan makanan di *request board*.
  - Mengisi dan memantau jurnal jejak makanan harian.

## 📦 Rincian Modul (Implementasi CRUD Lengkap)

Setiap modul dikerjakan oleh satu anggota dan terdiri dari halaman-halaman Flutter yang terhubung ke endpoint Django REST Framework (DRF) milik modul tersebut. Seluruh operasi CRUD dijalankan melalui endpoint API pada situs web Django.

### 1. Katalog Resep Bahan Sisa (TheMealDB API): Muhammad Ilhami Yasya

**Deskripsi:** Modul untuk mencari inspirasi resep masakan berdasarkan sisa bahan yang hampir kedaluwarsa.
**Model Dasar:** Menyimpan data resep favorit/*bookmark* dari API beserta catatan kustomisasi pengguna.
**Fitur CRUD:**

- **Create:** Menyimpan (*bookmark*) resep hasil pencarian dari TheMealDB ke daftar favorit pengguna di database Django.
- **Read:** Menampilkan hasil pencarian dari TheMealDB dan daftar resep yang sudah di-*bookmark*.
- **Update:** Mengedit catatan atau tips pribadi pada resep yang telah disimpan.
- **Delete:** Menghapus resep dari daftar *bookmark*.

### 2. Food Rescue Planner: Mutia Muthmainnah

**Deskripsi:** Perencana aksi untuk menyelamatkan bahan makanan dengan target dan metode yang jelas (misalnya dimasak atau diawetkan).
**Model Dasar:** Menyimpan nama bahan, jumlah, target tanggal, metode aksi, dan status progres (On Going, Success, Failed).
**Fitur CRUD:**

- **Create:** Membuat *rescue plan* baru dengan detail nama, jumlah, target, dan metode aksi.
- **Read:** Melihat daftar *rescue plan* beserta status progresnya.
- **Update:** Mengubah jumlah, target tanggal, metode aksi, atau status (menjadi Success/Failed).
- **Delete:** Menghapus rencana yang sudah dibatalkan atau tidak relevan.

**Integrasi:** *Rescue plan* yang berstatus Success atau Failed terhubung otomatis ke modul Jurnal Jejak Makanan (Georgius) untuk pencatatan akhir.

### 3. Resep Komunitas: Silvia Lalita Damayanti

**Deskripsi:** Ruang berbagi (*feed*) tempat pengguna mempublikasikan resep kreasi dari bahan sisa untuk menginspirasi pengguna lain.
**Model Dasar:** Menyimpan judul resep, deskripsi, daftar bahan sisa, langkah-langkah, dan relasi ke pembuat (*author*).
**Fitur CRUD:**

- **Create:** Menambahkan dan mempublikasikan resep kreasi sendiri.
- **Read:** Menjelajahi resep yang dibagikan pengguna lain dalam bentuk linimasa (*feed*).
- **Update:** Mengedit detail resep (judul, bahan, cara masak) yang dibuat sendiri.
- **Delete:** Menghapus resep pribadi dari *feed* komunitas.

### 4. Food Rescue Request Board: Reshandy Taftazani Aulya

**Deskripsi:** Papan interaktif bergaya forum bagi komunitas lokal untuk meminta sisa bahan makanan dalam jumlah kecil agar tidak perlu membeli baru.
**Model Dasar:** Menyimpan detail permintaan bahan, relasi peminta, dan status pemenuhan (status tersimpan: Pending, Ditawarkan, Terpenuhi; status efektif tambahan: Kedaluwarsa).
**Fitur CRUD:**

- **Create:** Memposting permintaan sisa bahan makanan yang spesifik.
- **Read:** Menampilkan papan berisi daftar permintaan bahan makanan dari pengguna lain.
- **Update:** Pengguna lain merespons dengan menekan tombol "Saya Punya!", dan pembuat post dapat mengubah status menjadi "Terpenuhi".
- **Delete:** Menghapus posting permintaan jika sudah tidak dibutuhkan atau sudah dibeli sendiri.

### 5. Jurnal Jejak Makanan: Georgius Satria Adibrata

**Deskripsi:** Modul rekam jejak pribadi (*tracker*) untuk menghitung dan mengevaluasi persentase makanan yang berhasil diselamatkan atau terbuang.
**Model Dasar:** Menyimpan log harian berupa nama makanan, jumlah, satuan (kg, gr, pcs, porsi, liter), status konsumsi (Terselamatkan/Terbuang), catatan, dan waktu pencatatan. Log yang berasal dari rescue plan ditandai otomatis.
**Fitur CRUD:**

- **Create:** Mencatat log riwayat makanan harian beserta status akhirnya.
- **Read:** Menampilkan log riwayat secara kronologis serta ringkasan persentase keberhasilan (*success rate*).
- **Update:** Mengedit nama, jumlah, satuan, status, atau catatan pada log yang salah input.
- **Delete:** Menghapus baris catatan riwayat dari jurnal.

Jurnal adalah data pribadi, jadi memerlukan login. Pengguna tamu diarahkan ke halaman login.

## 🔌 Daftar Endpoint Django REST Framework

Base URL: `https://reshandy-taftazani-savebite.pws.cs.ui.ac.id`


| Modul | Method | Endpoint | Fungsi |
| ----- | ----- | ----- | ----- |
| Autentikasi | POST | `/api/v1/auth/token/` | Login, mengembalikan token |
| Autentikasi | POST | `/api/v1/auth/register/` | Registrasi dan langsung login |
| Autentikasi | GET | `/api/v1/auth/me/` | Profil pengguna aktif, validasi token | 
| 1. Katalog Resep | GET | `/api/v1/katalog/recipes/` | Cari resep publik berdasarkan nama (`q`) dan/atau maks. 3 bahan sisa (`ingredients`) |
| 1. Katalog Resep | GET | `/api/v1/katalog/recipes/<meal_id>/` | Detail resep (bahan, cara memasak, tag) serta status *bookmark* pengguna aktif |
| 1. Katalog Resep | GET / POST | `/api/v1/katalog/bookmarks/` | Daftar *bookmark* milik pengguna aktif dan tambah *bookmark* (`{"meal_id": ...}`) |
| 1. Katalog Resep | GET / PATCH / DELETE | `/api/v1/katalog/bookmarks/<bookmark_id>/` | Detail, ubah catatan pribadi (`{"note": ...}`), dan hapus *bookmark* (`204`) |
| 2. Food Rescue Planner | GET / POST | `/api/v1/rescue-plans/` | Daftar dan tambah *rescue plan* |
| 2. Food Rescue Planner | GET / PATCH / DELETE | `/api/v1/rescue-plans/<id>/` | Detail, ubah, dan hapus *rescue plan* |
| 3. Resep Komunitas | GET / POST | `/api/v1/recipes/` | Daftar resep dan tambah resep (wajib login) |
| 3. Resep Komunitas | GET / PUT / PATCH / DELETE | `/api/v1/recipes/<id>/` | Detail (publik), ubah dan hapus resep (khusus penulis) |
| 4. Request Board | GET / POST | `/api/v1/requests/` | Daftar (filter `q`, `status`, `mine`, `sort`, pagination 20) dan tambah permintaan (dengan header `Idempotency-Key`) |
| 4. Request Board | GET / DELETE | `/api/v1/requests/<id>/` | Detail permintaan (publik) dan hapus permintaan (khusus owner, `204`) |
| 4. Request Board | GET / POST | `/api/v1/requests/<id>/offers/` | Daftar penawar (khusus owner, pagination 20) dan kirim penawaran bantuan (non-owner, body `{}`) |
| 4. Request Board | PATCH | `/api/v1/requests/<id>/selection/` | Pilih atau ganti penawar terpilih (khusus owner, `{"offer_id": <int>}`) |
| 4. Request Board | PATCH | `/api/v1/requests/<id>/status/` | Tandai permintaan terpenuhi (khusus owner, `{"status": "fulfilled"}`) |
| 4. Request Board | GET | `/api/v1/request-creations/<uuid:key>/` | Cek status idempotensi pembuatan permintaan setelah timeout |
| 5. Jurnal Jejak Makanan | GET / POST | `/jurnal/api/v1/food-logs/` | Daftar log makanan milik pengguna (filter query, status, date_from, date_to, page) dan tambah log makanan |
| 5. Jurnal Jejak Makanan | GET / PUT / PATCH / DELETE | `/jurnal/api/v1/food-logs/<id>/` | Detail, ubah (penuh/sebagian), dan hapus log makanan |
| 5. Jurnal Jejak Makanan | GET | `/jurnal/api/v1/food-logs/summary/` | Ringkasan jumlah dan persentase makanan terselamatkan/terbuang |

## 🔗 Alur Integrasi Data (Flutter & Django REST Framework)

1. **Pusat data di web Django (PWS):** Seluruh data aplikasi (akun pengguna, *bookmark* resep, *rescue plan*, resep komunitas, *request board*, dan jurnal) tersimpan di database situs web Django SaveBite yang sudah di-*deploy* di PWS. Aplikasi Flutter tidak menyimpan data statis; semua data berasal dari server.
2. **Web service (Django REST Framework):** Situs web Django menyediakan endpoint API menggunakan **Django REST Framework** (*serializer* dan *view/viewset*) untuk mengonversi data dari database menjadi format **JSON** serta memproses permintaan autentikasi dan manipulasi data.
3. **Komunikasi asinkron di Flutter:** Aplikasi Flutter mengirim permintaan HTTP secara asinkron (package http) ke endpoint API Django untuk mengambil, menambah, mengubah, maupun menghapus data. Autentikasi memakai token (Authorization: Token <token>) yang diperoleh saat login, dikelola oleh SaveBiteSessionClient dan disimpan dengan shared_preferences, lalu dikirim otomatis pada setiap permintaan.
4. **Penyajian UI:** Respons JSON yang diterima Flutter di-*parsing* ke dalam model Dart dan ditampilkan secara dinamis pada halaman masing-masing modul. Perubahan data di situs web akan terlihat di aplikasi, begitu pula sebaliknya.

## 🤖 AI Disclosure
### 1. Modul Katalog Resep Bahan Sisa - Muhammad Ilhami Yasya (2506593891)
Saya menggunakan **Antigravity (AI Coding Agent)** sebagai alat bantu selama pengembangan modul Katalog Resep Bahan Sisa pada proyek SaveBite (integrasi endpoint Django REST Framework `/api/v1/katalog/` serta implementasi Flutter di `lib/katalog/`), terutama sebagai pendamping *pair-programming*, *refactoring*, dan audit kasus batas (*edge case*). Perancangan kontrak API, batasan arsitektur agar bebas ketergantungan lintas modul, keselarasan dengan *design system* Figma dan pola `Provider` serta `StatefulWidget`, hingga verifikasi integrasi tetap saya kendalikan langsung. Setiap saran dari AI ditinjau ulang, disederhanakan dari *boilerplate* berlebih, dan disesuaikan dengan kebutuhan modul, termasuk penanganan *decoding* UTF-8, migrasi ke autentikasi token global (`SaveBiteSessionClient`), respons `204 No Content`, serta reset *state* ketika sesi berakhir (`401`). Rincian ruang lingkup bantuan, keputusan teknis, strategi pengarahan, contoh koreksi, dan validasi yang dijalankan tersedia pada dokumen berikut:

- [Dokumentasi AI Disclosure - Modul Katalog Resep Bahan Sisa](lib/katalog/AI_DISCLOSURE.md)

### 2. Modul Food Rescue Planner - Mutia Muthmainnah (2506625230)

Saya menggunakan **Claude AI dan ChatGPT** sebagai alat bantu selama pengembangan modul Food Rescue Planner pada aplikasi mobile SaveBite, terutama untuk memahami konsep dan alur implementasi Flutter, integrasi dengan Django REST Framework, komunikasi data melalui API, serta proses implementasi fitur *Food Rescue Plan*. Saya memanfaatkan AI dengan memberikan konteks kode dan permasalahan yang sedang dihadapi, kemudian mengajukan pertanyaan untuk memahami cara kerja kode, konsep yang digunakan, serta penyebab dan solusi dari kendala yang ditemukan selama pengembangan. AI juga membantu saya memahami proses *debugging* dan memastikan implementasi berjalan sesuai kebutuhan modul. Seluruh penjelasan dan saran yang diberikan AI saya pelajari, tinjau, dan sesuaikan kembali dengan kebutuhan proyek.

### 3. Modul Resep Komunitas - Silvia Lalita Damayanti (2506621863)
Saya menggunakan **Claude AI** sebagai alat bantu selama pengembangan modul Resep Komunitas pada aplikasi mobile SaveBite, terutama untuk memahami konsep Flutter, penyusunan struktur kode, mulai dari integrasi dengan Django REST Framework, proses pengambilan dan pengiriman data melalui API, logika autentikasi, menyusun widget sesuai UI aplikasi yang telah disepakati, hingga solusi perbaikan kode yang error. Strategi yang saya lakukan yaitu memberikan potongan kode, pesan error, dan konteks implementasi yang sedang dikerjakan, kemudian mengajukan pertanyaan mengenai konsep, penyebab masalah, dan alternatif perbaikan. Saya juga menggunakan AI untuk meninjau kesesuaian implementasi dengan checklist dan rubrik tugas, serta mengidentifikasi kemungkinan error yang belum terdeteksi oleh `flutter analyze`. Saran dari AI tidak selalu langsung sesuai dengan proyek saya. Oleh karena itu, seluruh saran yang diberikan tetap saya tinjau, serta saya sesuaikan kembali dengan kebutuhan proyek.

- [Claude AI - Membangun Aplikasi Menggunakan Flutter](https://claude.ai/share/fc4b9436-ab12-460a-afd2-357a43ab84cf)

### 4. Modul Food Rescue Request Board - Reshandy Taftazani Aulya (2506547651)
Saya menggunakan **Antigravity (AI Coding Agent)** sebagai alat bantu selama pengembangan modul Food Rescue Request Board pada aplikasi mobile SaveBite, terutama untuk membantu penulisan kode pada bagian yang rumit dan memerlukan ketelitian tinggi (seperti integrasi API, manajemen *state*, dan idempotensi), proses *debugging*, serta pembuatan *testing*. Selain itu, saya juga memanfaatkan AI sebagai *auto-tester* dengan menjalankannya langsung untuk menguji alur aplikasi secara otomatis, memverifikasi pengujian, hingga membantu penyiapan menjalankan aplikasi di emulator Android. Seluruh kode dan hasil pengujian yang dibantu AI tetap saya tinjau, validasi, dan sesuaikan kembali dengan kebutuhan proyek.

- [Antigravity - Analisis Progres & Perencanaan Modul Request Board](lib/request_board/ai_history/request_board_planning_and_progress_analysis.md) ([raw JSON](lib/request_board/ai_history/request_board_planning_and_progress_analysis.json))
- [Antigravity - Pengujian Live PWS, Perbaikan UI & Sinkronisasi Figma Request Board](lib/request_board/ai_history/request_board_testing_ui_and_figma_sync.md) ([raw JSON](lib/request_board/ai_history/request_board_testing_ui_and_figma_sync.json))
- [Antigravity - Menjalankan & Troubleshooting Flutter di Android Emulator](lib/request_board/ai_history/flutter_android_emulator_setup.md) ([raw JSON](lib/request_board/ai_history/flutter_android_emulator_setup.json))

### 5. Modul Jurnal Jejak Makanan - Georgius Satria Adibrata (2506589976)
Saya menggunakan Claude AI untuk memahami apa yang harus dilakukan untuk membuat modul saya. Saya mengikuti instruksi Claude, dan saya memahami kode yang dikirim Claude lewat ChatGPT. 

Saya menemukan masalah pada projek, dan saya menggunakan Claude untuk membantu menyelesaikannya (Cth: kelompok saya menggunnakan dua cara login yang berebda). Claude menemukan hal-hal yang perlu diperbaiki pada readme, seperti endpoint auth yang keliru, masih menyebut cookie dan pbp_django_auth padahal kita tidak pakai, dll. 

ChatGPT disini digunakan purely untuk memahami kode flutter pada modul saya sendiri. 

- [Claude AI - Pembuatan modul jurnal makanan](https://claude.ai/share/77ee0106-e4cf-4bb9-be1c-11f0d3854733)
- [ChatGPT - Explain Dart Concepts](https://chatgpt.com/share/6b190f28-d02c-83ec-bc4d-4cc1d8f48f01)