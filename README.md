<div align="center">
  <img src="assets/images/logo_saung_lobster.jpeg" alt="SaungLobster Logo" width="120" style="border-radius: 24px;" />

  <h1>SaungLobster</h1>
  <p><strong>Aplikasi Mobile Manajemen Rantai Pasok Lobster Air Tawar Multi-Role (Hub-and-Spoke)</strong></p>
  <p>Dibangun dengan Flutter, Dart, dan Cloud Firestore (100% Optimal pada Firebase Spark Plan)</p>

  <p>
    <a href="https://github.com/yogisupriyadi/saung-lobster-app/releases/latest">
      <img src="https://img.shields.io/badge/Release-v1.0.0-B91C1C?style=for-the-badge&logo=github" alt="Release v1.0.0" />
    </a>
    <a href="https://github.com/yogisupriyadi/saung-lobster-app/releases/download/v1.0.0/SaungLobster-v1.0.0-arm64.apk">
      <img src="https://img.shields.io/badge/Download_APK-30.32_MB-15803D?style=for-the-badge&logo=android&logoColor=white" alt="Download APK" />
    </a>
    <a href="./docs/">
      <img src="https://img.shields.io/badge/Laporan_%26_Docs-PDF-1B365D?style=for-the-badge&logo=adobeacrobatreader&logoColor=white" alt="Laporan PDF" />
    </a>
  </p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Dart-%5E3.14.0-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart" />
    <img src="https://img.shields.io/badge/Firebase-Auth_%26_Firestore-FFCA28?style=flat-square&logo=firebase&logoColor=black" alt="Firebase" />
    <img src="https://img.shields.io/badge/Android-compileSdk_37-3DDC84?style=flat-square&logo=android&logoColor=black" alt="Android" />
    <img src="https://img.shields.io/badge/Architecture-Hub--and--Spoke-6D28D9?style=flat-square" alt="Architecture" />
  </p>
</div>

---

## Tentang Proyek

**SaungLobster** adalah aplikasi *mobile* manajemen rantai pasok (*supply chain*) komoditas hidup lobster air tawar yang menghubungkan **Admin (Pengepul / Gudang Utama)**, **Petani (Pemasok Hulu)**, dan **Restoran (Pelanggan Hilir)** secara *real-time*.

Sistem dirancang dengan topologi **Hub-and-Spoke** serta isolasi hak akses tingkat server (**Firestore Security Rules**) sehingga kerahasiaan harga beli modal (HPP), daftar pemasok, dan pelanggan terjaga sepenuhnya. Seluruh penyimpanan media, notifikasi *real-time*, hingga pelabelan QR gudang dioptimalkan agar beroperasi 100% gratis pada **Firebase Spark Plan** tanpa *Firebase Storage* maupun *Cloud Functions*.

---

## Unduhan & Dokumentasi Cepat

| Resource | Deskripsi | Tautan |
| :--- | :--- | :--- |
| **Android APK (Release)** | Paket rilis teroptimasi R8 & `--split-per-abi` (`arm64-v8a`, **30,32 MB**) | [Download SaungLobster-v1.0.0-arm64.apk](https://github.com/yogisupriyadi/saung-lobster-app/releases/download/v1.0.0/SaungLobster-v1.0.0-arm64.apk) |
| **Halaman Rilis** | Catatan rilis lengkap dan aset biner `v1.0.0` | [GitHub Releases v1.0.0](https://github.com/yogisupriyadi/saung-lobster-app/releases/latest) |
| **Laporan & Dokumentasi** | Laporan lengkap (BAB I–V, Diagram UML, ERD NoSQL, & Hasil Pengujian) | [Buka Folder `docs/`](./docs/) |
| **Aturan Keamanan Server** | Implementasi *Role-Based Access Control* (RBAC) Cloud Firestore | [Lihat `firestore.rules`](./firestore.rules) |

---

## Video Demonstrasi & Showcase UI

> *Tambahkan tautan video demonstrasi YouTube dan tangkapan layar/GIF motionflow di folder `docs/media/` setelah proses rekaman selesai.*

<!--
Contoh saat video YouTube & screenshot sudah siap, hapus tanda komentar ini lalu ganti link-nya:
[![Tonton Video Demonstrasi SaungLobster](https://img.youtube.com/vi/VIDEO_ID_ANDA/maxresdefault.jpg)](https://youtu.be/VIDEO_ID_ANDA)
-->

- **Tema Visual:** *Crimson Liquid Glass UI* dengan dukungan penuh **Dark Mode** dan **Light Mode**.
- **Keamanan Interaksi:** Kontrol geser `GlassSlideToConfirm` (*haptic feedback*) pada seluruh aksi kritikal (ACC Timbang, Cairkan Dana, Restock QR, Checkout, Tandai Lunas, Terima Barang, dan Hapus Akun).
- **Performa Ringan:** *In-memory LRU cache* pada dekode Base64 (`AdaptivePhotoView`), `RepaintBoundary` pada daftar panjang, paginasi `.limit(20)`, *skeleton loading*, dan *offline banner* otomatis.

---

## Fitur Utama Berdasarkan Peran

### 1. Admin (Pusat Kendali & Gudang Utama)
- **Dashboard Analitik Laba HPP:** Pemantauan *real-time* Omzet, Modal HPP, Laba Kotor, Laba Lunas, Piutang Tempo, Kewajiban Cair Petani, grafik batang (`GlassBarChart`), filter periode (`Hari Ini`, `7 Hari`, `Bulan Ini`, `Semua`), dan ekspor **Rekap Laporan Laba HPP PDF**.
- **Sesi Penerimaan Panen:** Buka/tutup sesi panen dengan target kuota (kg), estimasi dana tampung, durasi, serta ACC timbangan atomik (`runTransaction`) dan unggah bukti pencairan dana (Base64).
- **Pos Timbang, Label QR 58 mm, Scan QR Restock & Traceability:** Buat batch hasil timbang (`SLB-YYYYMMDD-XXXX`), cetak **PDF Label Thermal 58 mm**, pindai QR dengan `MobileScanner` (dilengkapi senter & input manual) untuk *restock* otomatis **Anti Double-Restock**, serta tampilkan **Kartu Traceability** asal-usul petani.
- **Katalog, Pesanan, Member & Radius:** Kelola ukuran/harga (`hargaBeli`, `hargaJual`, `stok`, *Flash Stock*), lacak pengiriman (`Disortir` → `Dikirim` → `Selesai`), tinjau **Klaim DoA**, verifikasi akun mitra (`isVerified`), aktif/nonaktifkan akun (`isActive`), dan atur radius layanan dinamis (`1–500 km`).

### 2. Petani (Sisi Hulu — Terisolasi dari Data Restoran & `hargaJual`)
- **Pantau Sesi & Harga Beli Acuan:** Melihat kuota sesi penerimaan aktif secara *real-time* dan harga beli acuan per ukuran.
- **Pengajuan Setoran Panen:** Ajukan setoran ke sesi aktif atau mandiri dengan foto produk kamera/galeri (Base64 ≤ 300 KB), pilihan wadah, metode pencairan, dan validasi jarak GPS berbasis **Formula Haversine** (default 50 km).
- **Riwayat & Dokumen:** Ubah/batalkan setoran saat berstatus `Menunggu`, perbesar bukti transfer pencairan (*fullscreen zoom*), unduh **Bukti Setor Panen PDF**, kirim nota WhatsApp, dan **Chat Admin**.

### 3. Restoran (Sisi Hilir — Terisolasi dari Data Petani & `hargaBeli`)
- **Katalog Flash Stock:** Pantau stok segar per ukuran lengkap dengan hitung mundur *Flash Stock* yang sinkron dengan server.
- **Checkout Atomik & Kemasan:** Validasi jarak GPS, pilihan kondisi (`Lobster Hidup` / `Segar Dingin`), opsi kemasan (`Kardus` gratis, `Boks Styrofoam` +Rp25.000, `Keranjang Plastik` +Rp35.000), metode bayar (`Transfer Bank`, `QRIS`, `COD`, dan **`Tempo 7 Hari`** khusus akun terverifikasi), serta pemotongan stok atomik via `runTransaction`.
- **Konfirmasi Terima & Klaim Garansi Hidup (DoA):** Unggah bukti bayar, unduh **Invoice Resmi PDF**, konfirmasi barang diterima sehat, atau ajukan **Klaim DoA** disertai berat mati, catatan, dan bukti foto wajib.

### 4. Fitur Bersama (Semua Peran)
- **Autentikasi & Manajemen Akun:** Login, registrasi GPS, reset sandi via email, **Ubah Password Langsung** (re-autentikasi), serta **Hapus Akun Permanen** (khusus Petani & Restoran tanpa merusak riwayat pembukuan Admin).
- **Notifikasi Real-Time & In-App Chat:** *Pop-up* notifikasi lokal Android, *Floating Notification Bar*, lonceng ber-badge *unread*, serta ruang obrolan terisolasi `room_{partnerUid}` (teks, foto Base64, dan *chip* referensi transaksi `#PSK-...` / `#ORD-...`).

---

## Arsitektur Sistem & Basis Data

```mermaid
flowchart TB
    subgraph CLIENTS["Klien Mobile (Flutter & Dart — APK Release 30.32 MB)"]
        direction LR
        P["Petani (Hulu)"]
        A["Admin (Central Hub)"]
        R["Restoran (Hilir)"]
        P x--x|"Terisolasi Server"| R
    end

    <div align="center">
  <img src="assets/images/logo_saung_lobster.jpeg" alt="SaungLobster Logo" width="120" style="border-radius: 24px;" />

  <h1>SaungLobster</h1>
  <p><strong>Aplikasi Mobile Manajemen Rantai Pasok Lobster Air Tawar Multi-Role (Hub-and-Spoke)</strong></p>
  <p>Dibangun dengan Flutter, Dart, dan Cloud Firestore (100% Optimal pada Firebase Spark Plan)</p>

  <p>
    <a href="[https://github.com/yogisupriyadi/saung-lobster-app/releases/latest](https://github.com/yogisupriyadi/saung-lobster-app/releases/latest)">
      <img src="[https://img.shields.io/badge/Release-v1.0.0-B91C1C?style=for-the-badge&logo=github](https://img.shields.io/badge/Release-v1.0.0-B91C1C?style=for-the-badge&logo=github)" alt="Release v1.0.0" />
    </a>
    <a href="[https://github.com/yogisupriyadi/saung-lobster-app/releases/download/v1.0.0/SaungLobster-v1.0.0-arm64.apk](https://github.com/yogisupriyadi/saung-lobster-app/releases/download/v1.0.0/SaungLobster-v1.0.0-arm64.apk)">
      <img src="[https://img.shields.io/badge/Download_APK-30.32_MB-15803D?style=for-the-badge&logo=android&logoColor=white](https://img.shields.io/badge/Download_APK-30.32_MB-15803D?style=for-the-badge&logo=android&logoColor=white)" alt="Download APK" />
    </a>
    <a href="./docs/">
      <img src="[https://img.shields.io/badge/Laporan_%26_Docs-PDF-1B365D?style=for-the-badge&logo=adobeacrobatreader&logoColor=white](https://img.shields.io/badge/Laporan_%26_Docs-PDF-1B365D?style=for-the-badge&logo=adobeacrobatreader&logoColor=white)" alt="Laporan PDF" />
    </a>
  </p>

  <p>
    <img src="[https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white](https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white)" alt="Flutter" />
    <img src="[https://img.shields.io/badge/Dart-%5E3.14.0-0175C2?style=flat-square&logo=dart&logoColor=white](https://img.shields.io/badge/Dart-%5E3.14.0-0175C2?style=flat-square&logo=dart&logoColor=white)" alt="Dart" />
    <img src="[https://img.shields.io/badge/Firebase-Auth_%26_Firestore-FFCA28?style=flat-square&logo=firebase&logoColor=black](https://img.shields.io/badge/Firebase-Auth_%26_Firestore-FFCA28?style=flat-square&logo=firebase&logoColor=black)" alt="Firebase" />
    <img src="[https://img.shields.io/badge/Android-compileSdk_37-3DDC84?style=flat-square&logo=android&logoColor=black](https://img.shields.io/badge/Android-compileSdk_37-3DDC84?style=flat-square&logo=android&logoColor=black)" alt="Android" />
    <img src="[https://img.shields.io/badge/Architecture-Hub--and--Spoke-6D28D9?style=flat-square](https://img.shields.io/badge/Architecture-Hub--and--Spoke-6D28D9?style=flat-square)" alt="Architecture" />
  </p>
</div>

---

## Tentang Proyek

**SaungLobster** adalah aplikasi *mobile* manajemen rantai pasok (*supply chain*) komoditas hidup lobster air tawar yang menghubungkan **Admin (Pengepul / Gudang Utama)**, **Petani (Pemasok Hulu)**, dan **Restoran (Pelanggan Hilir)** secara *real-time*.

Sistem dirancang dengan topologi **Hub-and-Spoke** serta isolasi hak akses tingkat server (**Firestore Security Rules**) sehingga kerahasiaan harga beli modal (HPP), daftar pemasok, dan pelanggan terjaga sepenuhnya. Seluruh penyimpanan media, notifikasi *real-time*, hingga pelabelan QR gudang dioptimalkan agar beroperasi 100% gratis pada **Firebase Spark Plan** tanpa *Firebase Storage* maupun *Cloud Functions*.

---

## Unduhan & Dokumentasi Cepat

| Resource | Deskripsi | Tautan |
| :--- | :--- | :--- |
| **Android APK (Release)** | Paket rilis teroptimasi R8 & `--split-per-abi` (`arm64-v8a`, **30,32 MB**) | [Download SaungLobster-v1.0.0-arm64.apk](https://github.com/yogisupriyadi/saung-lobster-app/releases/download/v1.0.0/SaungLobster-v1.0.0-arm64.apk) |
| **Halaman Rilis** | Catatan rilis lengkap dan aset biner `v1.0.0` | [GitHub Releases v1.0.0](https://github.com/yogisupriyadi/saung-lobster-app/releases/latest) |
| **Laporan & Dokumentasi** | Laporan lengkap (BAB I–V, Diagram UML, ERD NoSQL, & Hasil Pengujian) | [Buka Folder `docs/`](./docs/) |
| **Aturan Keamanan Server** | Implementasi *Role-Based Access Control* (RBAC) Cloud Firestore | [Lihat `firestore.rules`](./firestore.rules) |

---

## Video Demonstrasi & Showcase UI

> *Tambahkan tautan video demonstrasi YouTube dan tangkapan layar/GIF motionflow di folder `docs/media/` setelah proses rekaman selesai.*

<!--
Contoh saat video YouTube & screenshot sudah siap, hapus tanda komentar ini lalu ganti link-nya:
[![Tonton Video Demonstrasi SaungLobster](https://img.youtube.com/vi/VIDEO_ID_ANDA/maxresdefault.jpg)](https://youtu.be/VIDEO_ID_ANDA)
-->

- **Tema Visual:** *Crimson Liquid Glass UI* dengan dukungan penuh **Dark Mode** dan **Light Mode**.
- **Keamanan Interaksi:** Kontrol geser `GlassSlideToConfirm` (*haptic feedback*) pada seluruh aksi kritikal (ACC Timbang, Cairkan Dana, Restock QR, Checkout, Tandai Lunas, Terima Barang, dan Hapus Akun).
- **Performa Ringan:** *In-memory LRU cache* pada dekode Base64 (`AdaptivePhotoView`), `RepaintBoundary` pada daftar panjang, paginasi `.limit(20)`, *skeleton loading*, dan *offline banner* otomatis.

---

## Fitur Utama Berdasarkan Peran

### 1. Admin (Pusat Kendali & Gudang Utama)
- **Dashboard Analitik Laba HPP:** Pemantauan *real-time* Omzet, Modal HPP, Laba Kotor, Laba Lunas, Piutang Tempo, Kewajiban Cair Petani, grafik batang (`GlassBarChart`), filter periode (`Hari Ini`, `7 Hari`, `Bulan Ini`, `Semua`), dan ekspor **Rekap Laporan Laba HPP PDF**.
- **Sesi Penerimaan Panen:** Buka/tutup sesi panen dengan target kuota (kg), estimasi dana tampung, durasi, serta ACC timbangan atomik (`runTransaction`) dan unggah bukti pencairan dana (Base64).
- **Pos Timbang, Label QR 58 mm, Scan QR Restock & Traceability:** Buat batch hasil timbang (`SLB-YYYYMMDD-XXXX`), cetak **PDF Label Thermal 58 mm**, pindai QR dengan `MobileScanner` (dilengkapi senter & input manual) untuk *restock* otomatis **Anti Double-Restock**, serta tampilkan **Kartu Traceability** asal-usul petani.
- **Katalog, Pesanan, Member & Radius:** Kelola ukuran/harga (`hargaBeli`, `hargaJual`, `stok`, *Flash Stock*), lacak pengiriman (`Disortir` → `Dikirim` → `Selesai`), tinjau **Klaim DoA**, verifikasi akun mitra (`isVerified`), aktif/nonaktifkan akun (`isActive`), dan atur radius layanan dinamis (`1–500 km`).

### 2. Petani (Sisi Hulu — Terisolasi dari Data Restoran & `hargaJual`)
- **Pantau Sesi & Harga Beli Acuan:** Melihat kuota sesi penerimaan aktif secara *real-time* dan harga beli acuan per ukuran.
- **Pengajuan Setoran Panen:** Ajukan setoran ke sesi aktif atau mandiri dengan foto produk kamera/galeri (Base64 ≤ 300 KB), pilihan wadah, metode pencairan, dan validasi jarak GPS berbasis **Formula Haversine** (default 50 km).
- **Riwayat & Dokumen:** Ubah/batalkan setoran saat berstatus `Menunggu`, perbesar bukti transfer pencairan (*fullscreen zoom*), unduh **Bukti Setor Panen PDF**, kirim nota WhatsApp, dan **Chat Admin**.

### 3. Restoran (Sisi Hilir — Terisolasi dari Data Petani & `hargaBeli`)
- **Katalog Flash Stock:** Pantau stok segar per ukuran lengkap dengan hitung mundur *Flash Stock* yang sinkron dengan server.
- **Checkout Atomik & Kemasan:** Validasi jarak GPS, pilihan kondisi (`Lobster Hidup` / `Segar Dingin`), opsi kemasan (`Kardus` gratis, `Boks Styrofoam` +Rp25.000, `Keranjang Plastik` +Rp35.000), metode bayar (`Transfer Bank`, `QRIS`, `COD`, dan **`Tempo 7 Hari`** khusus akun terverifikasi), serta pemotongan stok atomik via `runTransaction`.
- **Konfirmasi Terima & Klaim Garansi Hidup (DoA):** Unggah bukti bayar, unduh **Invoice Resmi PDF**, konfirmasi barang diterima sehat, atau ajukan **Klaim DoA** disertai berat mati, catatan, dan bukti foto wajib.

### 4. Fitur Bersama (Semua Peran)
- **Autentikasi & Manajemen Akun:** Login, registrasi GPS, reset sandi via email, **Ubah Password Langsung** (re-autentikasi), serta **Hapus Akun Permanen** (khusus Petani & Restoran tanpa merusak riwayat pembukuan Admin).
- **Notifikasi Real-Time & In-App Chat:** *Pop-up* notifikasi lokal Android, *Floating Notification Bar*, lonceng ber-badge *unread*, serta ruang obrolan terisolasi `room_{partnerUid}` (teks, foto Base64, dan *chip* referensi transaksi `#PSK-...` / `#ORD-...`).

---

## Arsitektur Sistem & Basis Data

```mermaid
flowchart TB
    subgraph CLIENTS["Klien Mobile (Flutter & Dart — APK Release 30.32 MB)"]
        direction LR
        P["Petani (Hulu)"]
        A["Admin (Central Hub)"]
        R["Restoran (Hilir)"]
        P x--x|"Terisolasi Server"| R
    end

    subgraph CLOUD["Firebase Spark Plan (Serverless / Gratis)"]
        direction TB
        AUTH["Firebase Authentication\n(Multi-Role, Re-Auth, Hapus Akun)"]
        RULES["Firestore Security Rules (RBAC)\n(Isolasi Role & Kunci stock_batches)"]
        DB[("Cloud Firestore Real-Time DB\n9 Koleksi Root + 1 Sub-koleksi\n6 Operasi runTransaction Atomik")]
        RULES --> DB
    end

    P <--> AUTH
    A <--> AUTH
    R <--> AUTH
    P <--> RULES
    A <--> RULES
    R <--> RULES
```

### Ringkasan Skema Cloud Firestore (9 Koleksi Root + 1 Sub-koleksi)
- `users/{uid}` — Profil multi-role, titik GPS, foto Base64, status `isActive` & `isVerified`.
- `settings/app_config` — Koordinat gudang utama, batas `maxRadiusKm` (`1–500 km`), & timer *Flash Stock*.
- `categories/{categoryId}` — Daftar ukuran lobster, `hargaBeli` (HPP), `hargaJual`, `stok`, & `kuotaSesi`.
- `intake_sessions/{sessionId}` — Sesi penerimaan panen terjadwal, `targetKuotaKg`, `terisiKg`, & dana tampung.
- `supplies/{supplyId}` — Transaksi setoran panen petani, hasil timbang aktual, foto panen, & bukti cair.
- `orders/{orderId}` — Transaksi pesanan restoran, biaya kemasan, tempo 7 hari, bukti bayar, & klaim DoA.
- `stock_batches/{batchId}` — Batch Pos Timbang (`SLB-YYYYMMDD-XXXX`), label QR 58 mm, & riwayat *traceability* (khusus Admin).
- `notifications/{notifId}` — Log notifikasi *real-time* lintas peran dengan pelacakan `readBy`.
- `chat_rooms/{roomId}/messages/{msgId}` — Ruang obrolan *Hub-and-Spoke* deterministik (`room_{partnerUid}`).

### 6 Operasi Transaksi Atomik (`runTransaction`)
1. `DataSaungLobster.terimaPasokan` — ACC timbangan, tambah stok kategori, & perbarui kuota sesi.
2. `DataSaungLobster.hapusPasokan` — Hapus setoran beserta *rollback* stok & kuota sesi.
3. `DataSaungLobster.tambahPesanan` — Validasi kecukupan stok, potong stok atomik, & simpan order + HPP.
4. `DataSaungLobster.editPesanan` — Penyesuaian selisih stok saat order diubah/pindah kategori.
5. `DataSaungLobster.hapusPesanan` — Pembatalan order disertai pengembalian stok kategori asal.
6. `BatchQrService.restockBatchAtomik` — Validasi status `Label Dicetak` (**Anti Double-Restock**) & tambah stok otomatis.

---

## Struktur Direktori Proyek

```text
saung-lobster-app/
├── android/app/
│   ├── build.gradle.kts             # compileSdk 37, Core Library Desugaring & R8 minify
│   ├── proguard-rules.pro           # Aturan proteksi kelas plugin saat release
│   └── src/main/AndroidManifest.xml # Izin kamera, GPS, dan notifikasi Android
├── assets/images/
│   └── logo_saung_lobster.jpeg      # Aset logo aplikasi & kop dokumen PDF
├── docs/                            # Laporan PDF & dokumentasi proyek
├── firestore.rules                  # Aturan keamanan & isolasi role server-side
├── test/                            # Unit test (stock_batch_test.dart & widget_test.dart)
└── lib/
    ├── main.dart                    # Entry point, AuthGate, Theme, Offline Banner
    ├── firebase_options.dart        # Konfigurasi FlutterFire CLI
    ├── models/                      # akun_pengguna, intake_session, pasokan, pesanan_restoran, stock_batch
    ├── state/                       # data_saung_lobster.dart (State global & transaksi)
    ├── services/                    # firebase, batch_qr, media_location, notification, chat, pdf_report
    ├── widgets/                     # komponen_ui.dart (Crimson Liquid Glass UI & LRU Cache)
    └── screens/                     # login, dashboard, admin, kelola_member, pos_timbang,
                                     # scan_qr_restock, petani, restoran, detail_transaksi,
                                     # notifikasi, chat, profil
```

---

## Instalasi & Menjalankan Secara Lokal

### Prasyarat
- Flutter SDK & Dart SDK `^3.14.0`
- Android Studio / Android SDK (`compileSdk 37`)
- Akun & konfigurasi proyek Firebase (`google-services.json` dan `firebase_options.dart`)

### Langkah Menjalankan
```bash
# 1. Clone repositori
git clone https://github.com/yogisupriyadi/saung-lobster-app.git
cd saung-lobster-app

# 2. Unduh seluruh dependensi
flutter pub get

# 3. Jalankan pada perangkat Android / emulator
flutter run

# 4. Build APK Release ringan (split per arsitektur ABI)
flutter build apk --release --split-per-abi
```

### Publikasi Aturan Keamanan Firestore
Salin isi file [`firestore.rules`](./firestore.rules) ke **Firebase Console → Firestore Database → Rules**, lalu klik **Publish** agar isolasi peran dan fitur manajemen akun berjalan di sisi server.

---

## Tim Pengembang

Proyek ini disusun untuk memenuhi tugas mata kuliah **Pemrograman Mobile II** — Program Studi Teknik Informatika, **Universitas Teknologi Bandung** (Kelas **TIF RP 24D CNS**, Tahun Akademik 2026/2027).

| Nama | NIM | GitHub |
| :--- | :--- | :--- |
| **Feisal Ramdhani Riyadi** | `24552011317` | [@feifeis17](https://github.com/feifeis17) |
| **Yogi Supriyadi** | `24552011248` | [@yogisupriyadi](https://github.com/yogisupriyadi) |

**Dosen Pengampu:** Dedi Rosadi, S.Kom.
