# Menjalankan & Troubleshooting Flutter di Android Emulator

- **Conversation ID:** `70c162d0-99b6-4c32-9b3f-7ead0a63aac2`
- **Exported At:** `2026-12-08T23:04:40Z`
- **Total Steps (Raw):** 15
- **Raw Log:** [flutter_android_emulator_setup.json](flutter_android_emulator_setup.json)

---

## User (`step 0` | `2026-12-08T22:28:15Z`)

gimana mau ngejalanin flutternya di android studio emulator

<details>
<summary>Aksi Agent (3 tool call)</summary>

- `read_file` - d:\\Computer Science Course\\savebite_mobile\\README.md
- `run_command` - Check Flutter emulators and devices
- `read_file` - d:\\Computer Science Course\\savebite_mobile\\pubspec.yaml

</details>

## Assistant (`step 6` | `2026-12-08T22:28:35Z`)

Di laptop kamu sudah terdeteksi 1 emulator Android Studio yang siap dipakai: **`Medium_Phone_API_37.0`**. Ada dua cara untuk menjalankannya:

### Cara 1: Lewat Terminal (Paling Cepat)
Jalankan perintah berikut di terminal pada folder proyek (`savebite_mobile`):

1. **Nyalakan emulator:**
   ```powershell
   flutter emulators --launch Medium_Phone_API_37.0
   ```
2. **Tunggu emulator sampai masuk ke home screen Android**, lalu pastikan sudah terdeteksi:
   ```powershell
   flutter devices
   ```
   *(Nanti akan muncul device Android baru, biasanya dengan ID `emulator-5554`.)*
3. **Jalankan aplikasi Flutter:**
   ```powershell
   flutter pub get
   flutter run -d emulator-5554
   ```
   *(Ganti `emulator-5554` sesuai ID yang muncul di langkah 2. Saat sudah jalan, tekan `r` di terminal untuk hot reload atau `R` untuk hot restart.)*

---

### Cara 2: Lewat Android Studio
1. Buka **Android Studio** lalu buka **Device Manager** (ikon HP di sisi kanan).
2. Klik tombol **▶ (Play)** pada **Medium Phone API 37.0** sampai emulator menyala.
3. Setelah menyala:
   - Jika run dari **Android Studio**: pilih device tersebut di dropdown toolbar atas, lalu klik **Run (▶)**.
   - Jika run dari **VS Code / editor ini**: klik nama device di pojok kanan bawah status bar → pilih emulator Android tersebut → tekan **F5** (atau jalankan `flutter run` di terminal).

Kalau mau, aku juga bisa langsung bantu nyalakan emulatornya dan jalankan `flutter run` dari sini. Mau langsung dicoba?

## User (`step 7` | `2026-12-08T22:29:37Z`)

masalahnya dia keatas gini, kepotong jadinya

<details>
<summary>Aksi Agent (3 tool call)</summary>

- `read_file` - C:\\Users\\Reshandy Taftazani A\\.android\\avd\\Medium_Phone_API_37.0.avd\\emulator-user.ini
- `run_command` - Locate AVD directory
- `read_file` - C:\\Users\\Reshandy Taftazani A\\.android\\avd\\Medium_Phone.avd\\emulator-user.ini

</details>

## Assistant (`step 14` | `2026-12-08T22:30:07Z`)

Itu posisi window emulatornya naik keluar batas atas layar (atau ukurannya terlalu besar untuk resolusi layar), jadi title bar-nya kepotong.

### 1. Cara cepat menurunkan window sekarang juga
1. Klik window emulator (atau klik ikon emulatornya di **Taskbar**) supaya fokus.
2. Tekan **`Alt + Space`**, lalu tekan **`M`** (*Move*).
3. Tekan tombol **Panah Bawah (`↓`)** beberapa kali (atau tekan sekali lalu langsung gerakkan mouse ke bawah).
4. Kalau posisinya sudah pas, klik kiri atau tekan **Enter**.

*(Alternatif lain: klik emulator lalu tekan **`Win + Panah Kiri`** atau **`Win + Panah Kanan`** supaya langsung masuk ke dalam layar.)*

### 2. Kalau ukurannya terlalu besar
- Setelah title bar/pinggirannya terlihat, tarik salah satu sudut window emulator untuk mengecilkannya.
- Atau, kalau mau **tidak pernah kepotong lagi**, tempelkan emulator di dalam Android Studio:
  1. Buka Android Studio → **Settings** (`Ctrl + Alt + S`).
  2. Masuk ke **Tools → Emulator**.
  3. Centang **Launch in the Running Devices tool window** → **Apply / OK**.
  4. Tutup emulator yang lama, lalu nyalakan ulang dari **Device Manager** di Android Studio. Nanti emulator tampil rapi di panel samping Android Studio.

Kalau cara `Alt + Space` → `M` belum mempan, bilang ya—aku bisa bantu atur skala/posisi default-nya langsung di [emulator-user.ini](file:///C:/Users/Reshandy%20Taftazani%20A/.android/avd/Medium_Phone.avd/emulator-user.ini).
