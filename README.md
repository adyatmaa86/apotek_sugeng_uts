<div align="center">

<img src="apotek_online_uts/assets/images/logo.png" alt="Logo Apotek Sugeng" width="120" />

# Apotek Sugeng — Sistem Toko Online Apotek & Alat Kesehatan

**Platform e-Commerce Apotek Terdistribusi (Mobile Pembeli • Mobile Kurir • Web Admin & REST API)**  
*Kelompok **Pandawa + 1** — Mata Kuliah Sistem Terdistribusi & Pemrograman Aplikasi Perangkat Bergerak*

[![Backend](https://img.shields.io/badge/Backend-Laravel%20REST%20API-FF2D20?style=for-the-badge&logo=laravel&logoColor=white)](https://apoteksugeng.dyt.my.id/docs/api)
[![Mobile](https://img.shields.io/badge/Mobile-Flutter%20%2B%20Provider-02569B?style=for-the-badge&logo=flutter&logoColor=white)](#3-cara-menjalankan)
[![Payment](https://img.shields.io/badge/Payment-Xendit%20%26%20S%20Pay-0066FF?style=for-the-badge)](#5-fitur-utama--aturan-bisnis)
[![Shipping](https://img.shields.io/badge/Shipping-RajaOngkir%20Multi--Kurir-0D9488?style=for-the-badge)](#5-fitur-utama--aturan-bisnis)
[![Realtime](https://img.shields.io/badge/Realtime-Pusher%20%26%20FCM-F59E0B?style=for-the-badge)](#5-fitur-utama--aturan-bisnis)

[Tim Penyusun](#-1-tim-penyusun) • [Arsitektur](#-arsitektur-sistem) • [Alamat Server](#-2-alamat-server) • [Cara Menjalankan](#-3-cara-menjalankan) • [Akun Uji](#-4-akun-uji) • [Fitur & Aturan](#-5-fitur-utama--aturan-bisnis) • [Pernyataan AI](#-6-pernyataan-pemakaian-kecerdasan-buatan-ai-usage-statement)

</div>

---

## 🧩 Arsitektur Sistem

Sistem terdiri dari **3 modul utama** yang saling terhubung melalui REST API terpusat:

```mermaid
flowchart LR
    A["📱 Flutter Pembeli<br/>(apotek_online_uts)"] -->|REST API + JWT| P["🌐 Server Proxy<br/>apoteksugeng.dyt.my.id"]
    B["🛵 Flutter Kurir<br/>(kurir_sugeng)"] -->|REST API + JWT| P
    C["🖥️ Admin Web<br/>(/admin/login)"] --> P
    P --> L["⚙️ Laravel Backend<br/>(Bapotek_online_uts)"]
    L --> DB[("🗄️ Database")]
    L --> X["💳 Xendit<br/>(QRIS & VA)"]
    L --> R["📦 RajaOngkir<br/>(JNE, J&T, POS, TIKI, SiCepat)"]
    L --> W["💬 Pusher & FCM<br/>(Chat & Notifikasi)"]
```

---

## 👥 1. Tim Penyusun

| No | Nama Mahasiswa | NIM | Peran |
|:--:|---|---|---|
| 1 | **Achmad Helmy Aziz Adyatma** | `24102001` | Project Manager |
| 2 | **Rifqi Bintang Syahputra** | `24102017` | Backend Developer |
| 3 | **Risky Putra Adielia** | `24102020` | Frontend Developer |
| 4 | **Muhamad Septiyan** | `24102035` | UI/UX Designer |
| 5 | **Sandy Agustiya Saputra** | `24102037` | Frontend Developer |
| 6 | **Zayyan Muhammad Ihsan Syafatullah** | `24102039` | Backend Developer |

---

## 🌐 2. Alamat Server

### 🚀 A. Server Produksi / Proxy (Akses Publik)

| Layanan | Alamat URL | Keterangan |
|---|---|---|
| **Domain Utama** | `https://apoteksugeng.dyt.my.id` | Alamat publik server proxy |
| **Base URL REST API** | `https://apoteksugeng.dyt.my.id/api` | Endpoint API untuk aplikasi Flutter |
| **Panel Admin Web** | `https://apoteksugeng.dyt.my.id/admin/login` | Pengelolaan produk, pesanan, refund, kurir, & log pembayaran |
| **Dokumentasi Swagger** | `https://apoteksugeng.dyt.my.id/docs/api` | Dokumentasi interaktif endpoint REST API |

### ⚙️ B. Konfigurasi Base URL di Aplikasi Mobile

| Aplikasi | File Konfigurasi | Nilai Default |
|---|---|---|
| **Pembeli** (`apotek_online_uts`) | `apotek_online_uts/lib/services/dio_client.dart` (`DioClient.baseUrl`) | `https://apoteksugeng.dyt.my.id/api` *(bisa dioverride via `--dart-define=API_BASE_URL=...`)* |
| **Kurir** (`kurir_sugeng`) | `kurir_sugeng/lib/config/konfigurasi_kurir.dart` (`KonfigurasiKurir.baseUrl`) | `https://apoteksugeng.dyt.my.id/api` |

> [!TIP]
> **Pengembangan Lokal:**
> - **Emulator Android (AVD):** `http://10.0.2.2:8000/api`
> - **Desktop / Web / iOS Simulator:** `http://127.0.0.1:8000/api`
> - **Perangkat Fisik (Real Device):** Gunakan IP LAN laptop pada Wi-Fi yang sama (`http://192.168.x.x:8000/api`) dan jalankan Laravel dengan `--host=0.0.0.0`.

---

## 🛠️ 3. Cara Menjalankan

<details open>
<summary><strong>1️⃣ Backend & Admin Web Laravel (<code>Bapotek_online_uts</code>)</strong></summary>

```bash
cd Bapotek_online_uts
composer install
cp .env.example .env
php artisan key:generate
```

1. Sesuaikan konfigurasi database, JWT, Xendit, dan RajaOngkir di file `.env`.
2. Jalankan migrasi, seeder, build aset (Swagger UI & CSS), dan jalankan server:

```bash
php artisan migrate:fresh --seed
npm install && npm run build
php artisan serve --port=8000
```

</details>

<details open>
<summary><strong>2️⃣ Aplikasi Mobile Pembeli (<code>apotek_online_uts</code>)</strong></summary>

```bash
cd apotek_online_uts
flutter pub get
flutter run
```

*Build APK rilis:*
```bash
flutter build apk --release
```

</details>

<details open>
<summary><strong>3️⃣ Aplikasi Mobile Kurir (<code>kurir_sugeng</code>)</strong></summary>

```bash
cd kurir_sugeng
flutter pub get
flutter run
```

*Build APK rilis:*
```bash
flutter build apk --release
```

</details>

---

## 🔐 4. Akun Uji

Kredensial berikut dibuat otomatis oleh `DatabaseSeeder` dan `AdminUserSeeder` pada lingkungan lokal (`APP_ENV=local`):

| Peran | Email | Password | Keterangan |
|---|---|---|---|
| **Demo Pembeli / Admin API** | `uts@apotek.test` | `12345678` | Profil `Ceo Adyatma86` (`is_admin = true`) beserta data produk, kurir, & contoh pesanan |
| **Admin Panel Web** | `admin@apotek.test` | `12345678` | Akses dashboard admin pada `/admin/login` |

> [!NOTE]
> - **Mode Guest:** Aplikasi pembeli dapat langsung dijelajahi tanpa login (katalog & keranjang tamu), dan akan diarahkan login saat checkout/transaksi.
> - **Daftar Baru & Google Sign-In:** Penguji juga dapat membuat akun baru melalui tab **Daftar Baru** atau tombol **Masuk dengan Google**.

---

## ⚡ 5. Fitur Utama & Aturan Bisnis

| Kategori | Detail Implementasi |
|---|---|
| **Aturan Apotek** | • Produk bertanda `perlu_resep = true` wajib menyertakan nomor resep saat checkout (`422` jika kosong).<br>• Pembelian melebihi `stok` atau `batas_per_pembelian` ditolak server dengan `409 Conflict`.<br>• Perhitungan subtotal, ongkir, & total divalidasi penuh di server Laravel. |
| **Idempotensi** | Header `X-Kunci-Idempoten` (UUID) mencegah pesanan/pemotongan stok ganda saat retry jaringan. |
| **Pembayaran** | **COD**, **Sugeng Pay (S Pay)** (saldo, top up, & refund), dan **Xendit** (**QRIS, BRI VA, BCA VA, MANDIRI VA**) dengan verifikasi `x-callback-token` dan `PaymentLog`. |
| **Pengiriman** | Integrasi **RajaOngkir** multi-kurir (`JNE`, `J&T`, `POS`, `TIKI`, `SiCepat`) + pelacakan lokasi kurir real-time dari `kurir_sugeng`. |
| **State Management** | Menggunakan `Provider` (`AuthController`, `KeranjangController`, `SpayProvider`, `ChatProvider`, `KurirProvider`). |
| **Referensi API** | Seluruh rute terdaftar di `Bapotek_online_uts/routes/api.php` dan terdokumentasi di `/docs/api`. |

---

## 🤖 6. Pernyataan Pemakaian Kecerdasan Buatan (AI Usage Statement)

Sebagai bentuk transparansi akademik, proyek ini memanfaatkan kecerdasan buatan (*Artificial Intelligence* / AI) sebagai alat bantu asistensi pengembangan (*AI-assisted development*):

### 🛠️ Alat AI yang Digunakan
- **Google Gemini / Antigravity Agentic Assistant** — mitra diskusi (*pair programmer*), perancangan arsitektur, audit bug/keamanan, dan penyusunan dokumentasi teknis.
- **OpenCode** — penelusuran galat (*debugging*), analisis pesan *error*, dan perbaikan kendala pada kode.

### 📌 Ruang Lingkup Pemanfaatan
1. **Perancangan Domain & Arsitektur:** Pemodelan aturan bisnis apotek (`perlu_resep`, batas pembelian, idempotensi `X-Kunci-Idempoten`, siklus status pesanan, serta skema top up & refund S Pay).
2. **Asistensi Implementasi & Refactoring:** Penyusunan *boilerplate* migrasi, seeder, controller Laravel, serta migrasi state management Flutter ke `Provider`.
3. **Debugging & Audit Keamanan:** Perbaikan bug logika backend (validasi token webhook, `lockForUpdate()` untuk saldo/stok, proteksi IDOR) dan sinkronisasi UI Flutter.
4. **Dokumentasi Teknis:** Penyusunan dan perapian `README.md` serta ringkasan spesifikasi sistem.

> [!IMPORTANT]
> **Tanggung Jawab & Integritas Akademik:**  
> AI digunakan sebatas **alat bantu asistensi**, bukan pengganti pemahaman konseptual. Seluruh integrasi layanan pihak ketiga (Xendit, RajaOngkir, Google Sign-In, Pusher, Firebase/FCM), konfigurasi server & database, pengujian fungsional, dan kode akhir telah dipelajari, divalidasi, serta **dipertanggungjawabkan sepenuhnya oleh tim penyusun**.

---

<div align="center">
<sub>Dibuat oleh Kelompok <strong>Pandawa + 1</strong> • Proyek UAS PAPB & Sistem Terdistribusi</sub>
</div>
