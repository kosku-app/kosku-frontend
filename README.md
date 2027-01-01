# Budgetin v1.1.0

Aplikasi manajemen keuangan dan anggaran pribadi (*budgeting*) berbasis Flutter dengan backend Supabase. Dibuat untuk memenuhi Tugas Besar mata kuliah **Pemrograman IV (Pemrograman Mobile)** — **Universitas Logistik dan Bisnis Internasional (ULBI)**.

---

## Anggota Kelompok 5 – Sobat Hemat

| No | Nama | NPM | Kontribusi Utama |
| :--- | :--- | :--- | :--- |
| 1 | Affifah Putri Deza | 714240001 | Inisialisasi repositori & README, setup tema dan UI (*splash screen*, *login*, beranda, *curved navigation bar*, *color picker*), CRUD transaksi awal (lokal), halaman *register* dengan transisi *wave* (PR #2), fitur edit profil & *avatar* (PR #3), perekaman & produksi akhir video demo, serta penyusunan laporan akhir bersama tim. |
| 2 | Al Yasmin Assa'diyah | 714240014 | Integrasi backend Supabase & finalisasi v1.0.0, *merge* PR #1 (`feat/budget-profile`), ikon aplikasi & perapihan `pubspec.yaml`, integrasi autentikasi & transaksi Supabase lanjutan serta *budget cycle formatter* (`feat/supabase-integration`), pengujian API di Postman (`Budgetin API (Supabase)`), persiapan & perekaman demo bersama tim, serta penyusunan laporan akhir bersama tim. |

---

## Deskripsi Aplikasi

**Budgetin** adalah aplikasi pencatatan pemasukan dan pengeluaran untuk membantu pengguna—terutama mahasiswa atau anak kos—memantau anggaran bulanan, mencatat transaksi secara terstruktur, dan menjaga ritme pengeluaran sesuai siklus anggaran.

### Fitur Utama
- **Autentikasi Pengguna:** halaman *splash screen*, *login*, *register* (dengan transisi *wave*), dan *logout* terintegrasi Supabase Auth.
- **Beranda & Navigasi:** ringkasan saldo/anggaran dengan *curved navigation bar*.
- **Manajemen Transaksi (CRUD):** tambah, lihat, ubah, dan hapus data transaksi yang terhubung ke Supabase.
- **Siklus Anggaran (*Budget Cycle Formatter*):** pengaturan tampilan periode/siklus tanggal anggaran.
- **Profil & Personalisasi:** edit profil pengguna, foto profil (*avatar*), serta pilihan warna/tema (*color picker* & mode tampilan).

*(Catatan data default: nilai default `monthly_budget` pada backend adalah Rp1.500.000; pada pengujian/video demo nominal target anggaran dan pemasukan disesuaikan menjadi Rp1.000.000.)*

---

## Teknologi yang Digunakan
- **Frontend:** Flutter (Dart)
- **Backend & Database:** Supabase (Auth & REST API / PostgreSQL)
- **Pengujian API:** Postman (`Budgetin API (Supabase)`)

*(Cek kembali daftar package utama jika ingin ditambahkan sesuai `pubspec.yaml` terbaru.)*

---

## URL API

Backend menggunakan **Supabase**.

- **Base URL:** `https://xatwsgppfxrjabjytqzo.supabase.co`
- **Auth Endpoint:**
  - `POST /auth/v1/token?grant_type=password` (Login)
  - `POST /auth/v1/signup` (Register)
  - `POST /auth/v1/logout` (Logout)
- **REST API Endpoint:**
  - `GET /rest/v1/profiles` (Get My Profile)
  - `GET /rest/v1/transactions` (Get All / Filter by Type / by ID)
  - `POST /rest/v1/transactions` (Create Transaction)
  - `PATCH /rest/v1/transactions?id=eq.<id>` (Update Transaction)
  - `DELETE /rest/v1/transactions?id=eq.<id>` (Delete Transaction)

> **Catatan keamanan:** `anon key` / API key tidak dicantumkan secara terbuka di README. Silakan konfigurasikan melalui file `.env` lokal.
---

## Akun Demo untuk Login

Gunakan akun berikut untuk mencoba aplikasi:

- **Username / Akun Demo:** `budgetin` `[CEK APAKAH LOGIN PAKAI USERNAME ATAU EMAIL]`
- **Email:** `budgetin@budgetin.app`
- **Password:** `budgetin123` `[VERIFIKASI PASSWORD AKTIF]`

---

## Cara Menjalankan Aplikasi

### Prasyarat
- Flutter SDK sudah terinstal (`flutter doctor` berjalan baik)
- Android Studio / emulator atau perangkat fisik Android

### Langkah-langkah (dari Source Code)
1. *Clone* repositori:
   ```bash
   git clone [https://github.com/kosku-app/kosku-frontend.git](https://github.com/kosku-app/kosku-frontend.git)
   cd kosku-frontend
   ```
   *(Pastikan menggunakan branch `main` terbaru setelah seluruh fitur di-merge.)*

2. Instal *dependencies*:
   ```bash
   flutter pub get
   ```

3. Konfigurasi *environment* (jika proyek menggunakan file `.env`):
   Salin file `.env.example` menjadi `.env`, lalu isi URL Supabase dan *anon key* proyekmu:
   ```bash
   cp .env.example .env
   ```
   *(Variabel yang dibutuhkan mengikuti isi `.env.example`.)*

4. Jalankan aplikasi:
   ```bash
   flutter run
   ```

5. *(Opsional)* Build APK versi *release*:
   ```bash
   flutter build apk --release
   ```

### Instalasi Langsung via APK
File **`Budgetin_v1.1.0_Kelompok5.apk`** tersedia di dalam arsip pengumpulan. Pasang langsung di perangkat Android (aktifkan izin *Install from unknown sources* jika diminta).

---

## Video Demo Aplikasi

- **Link Video Demo (Google Drive / YouTube):** `https://drive.google.com/drive/folders/1KbxurfcAZZQ334SsqHqqCgRQ5loGKk0b?usp=sharing`

---

## Repositori & Tautan Terkait
- **Repository GitHub:** https://github.com/kosku-app/kosku-frontend
- **Dokumentasi Lengkap (PDF):** tersedia di dalam arsip pengumpulan (`Laporan_Budgetin_v1.1.0_Kelompok5_SobatHemat.pdf`)
