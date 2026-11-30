import 'dart:async';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:saunglobster/models/akun_pengguna.dart';
import 'package:saunglobster/models/intake_session.dart';
import 'package:saunglobster/models/pasokan.dart';
import 'package:saunglobster/models/pesanan_restoran.dart';
import 'package:saunglobster/services/chat_service.dart';
import 'package:saunglobster/services/media_location_service.dart';
import 'package:saunglobster/services/notification_service.dart';

class DataSaungLobster extends ChangeNotifier {
  static final DataSaungLobster instance = DataSaungLobster._();

  DataSaungLobster._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  // =====================================================
  // 0. TEMA, KEMASAN, METODE BAYAR & PENCAIRAN
  // =====================================================
  bool isDarkMode = true;

  void toggleTheme() {
    isDarkMode = !isDarkMode;
    notifyListeners();
  }

  static const List<String> daftarWadah = [
    'Kardus',
    'Boks Styrofoam',
    'Keranjang Plastik',
  ];

  static const Map<String, double> tarifKemasan = {
    'Kardus': 0,
    'Boks Styrofoam': 25000,
    'Keranjang Plastik': 35000,
  };

  static const Map<String, String> deskripsiKemasan = {
    'Kardus':
        'Gratis • Dilapisi pengaman lembap, garansi 100% hidup untuk order Lobster Hidup',
    'Boks Styrofoam':
        'Insulasi suhu dingin + es gel, cocok perjalanan menengah/jauh',
    'Keranjang Plastik':
        'Sirkulasi udara maksimal, praktis untuk muatan besar & bongkar muat',
  };

  static const List<String> daftarMetodeBayarResto = [
    'Transfer Bank (BCA / Mandiri)',
    'QRIS SaungLobster',
    'COD (Tunai saat Terima)',
    'Tempo 7 Hari (Invoice B2B)',
  ];

  static const List<String> daftarMetodeCairPetani = [
    'Transfer Bank',
    'E-Wallet (DANA / GoPay)',
    'Tunai di Lokasi',
  ];

  static const List<(String, double, double)> presetLokasiKBP = [
    ('Jl. Parahyangan Raya Kav. 12, Kota Baru Parahyangan', -6.8614, 107.4758),
    ('Tatar Ratnasasih No. 24, Kota Baru Parahyangan', -6.8542, 107.4685),
    ('Jl. Bujanggamanik No. 05, Kota Baru Parahyangan', -6.8588, 107.4792),
    ('Tatar Jingganagara No. 14, Kota Baru Parahyangan', -6.8685, 107.4640),
    ('Tatar Wangsakerta Blok C-08, Kota Baru Parahyangan', -6.8718, 107.4862),
  ];

  // =====================================================
  // 1. KONFIGURASI GUDANG & REAL-TIME FIRESTORE SYNC
  // =====================================================
  double maxRadiusKm = 50.0;
  String gudangAlamat =
      'Jl. Parahyangan Raya Kav. 12, Kota Baru Parahyangan, Padalarang';
  String gudangKota = 'Bandung Barat';
  double gudangLat = -6.8614;
  double gudangLng = 107.4758;
  DateTime akhirSesiStok = DateTime.now().add(const Duration(hours: 4));

  bool isLoadingFirestore = false;
  String? firestoreError;
  String? _syncedUid;
  String? _syncedPeran;

  int suppliesLimit = 20;
  int ordersLimit = 20;
  bool hasMoreSupplies = false;
  bool hasMoreOrders = false;

  bool _configReady = false;
  bool _categoriesReady = false;
  bool _suppliesReady = false;
  bool _ordersReady = false;
  bool _sessionsReady = false;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _configSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _categoriesSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _suppliesSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ordersSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sessionsSub;

  AkunPengguna? akunAktif;
  final List<AkunPengguna> daftarAkun = [];

  void setAkunAktif(AkunPengguna? akun) {
    akunAktif = akun;
    if (akun != null) {
      final idx = daftarAkun.indexWhere((a) => a.id == akun.id);
      if (idx == -1) {
        daftarAkun.add(akun);
      } else {
        daftarAkun[idx] = akun;
      }
      if (_syncedUid != akun.id || _syncedPeran != akun.peran) {
        mulaiSinkronisasiFirestore(akun);
      }
      NotificationService.instance.mulaiDengarkanNotifikasi(
        uid: akun.id,
        peran: akun.peran,
      );
      ChatService.instance.mulaiPantauUnread(
        uid: akun.id,
        peran: akun.peran,
      );
    } else {
      hentiSinkronisasiFirestore();
    }
    notifyListeners();
  }

  /// Memulai langganan real-time Cloud Firestore sesuai isolasi peran pengguna.
  void mulaiSinkronisasiFirestore(AkunPengguna akun) {
    _batalkanSemuaListener();

    _syncedUid = akun.id;
    _syncedPeran = akun.peran;
    firestoreError = null;
    isLoadingFirestore = true;

    final isAdmin = akun.peran == 'Admin';
    final isPetani = akun.peran == 'Petani';
    final isRestoran = akun.peran == 'Restoran';

    _configReady = false;
    _categoriesReady = false;
    _suppliesReady = isRestoran; // Restoran tidak memuat supplies
    _ordersReady = isPetani; // Petani tidak memuat orders
    _sessionsReady = isRestoran; // Restoran tidak memuat intake_sessions

    if (isRestoran) {
      pasokan.clear();
      intakeSessions.clear();
    }
    if (isPetani) {
      pesanan.clear();
    }

    // 1. settings/app_config
    _configSub = _db.collection('settings').doc('app_config').snapshots().listen(
      (doc) {
        if (doc.exists && doc.data() != null) {
          final d = doc.data()!;
          maxRadiusKm = (d['maxRadiusKm'] as num?)?.toDouble() ?? 50.0;
          gudangAlamat = (d['gudangAlamat'] as String?) ?? gudangAlamat;
          gudangKota = (d['gudangKota'] as String?) ?? gudangKota;
          gudangLat = (d['gudangLat'] as num?)?.toDouble() ?? -6.8614;
          gudangLng = (d['gudangLng'] as num?)?.toDouble() ?? 107.4758;
          final rawAkhir = d['akhirSesiFlashStock'];
          if (rawAkhir is Timestamp) {
            akhirSesiStok = rawAkhir.toDate();
          } else if (rawAkhir is String) {
            akhirSesiStok = DateTime.tryParse(rawAkhir) ?? akhirSesiStok;
          }
          MediaLocationService.instance.setCachedConfig(
            AppLocationConfig(
              maxRadiusKm: maxRadiusKm,
              gudangAlamat: gudangAlamat,
              gudangKota: gudangKota,
              gudangLat: gudangLat,
              gudangLng: gudangLng,
            ),
          );
        }
        _configReady = true;
        _updateLoadingState();
      },
      onError: _tanganiStreamError,
    );

    // 2. categories
    _categoriesSub = _db.collection('categories').snapshots().listen(
      (snap) {
        final docs = snap.docs.toList()
          ..sort((a, b) {
            final ua = (a.data()['urutan'] as num?)?.toInt() ?? 999;
            final ub = (b.data()['urutan'] as num?)?.toInt() ?? 999;
            if (ua != ub) return ua.compareTo(ub);
            final na = (a.data()['nama'] as String?) ?? a.id;
            final nb = (b.data()['nama'] as String?) ?? b.id;
            return na.compareTo(nb);
          });

        daftarKategori.clear();
        kategoriDocIds.clear();
        hargaBeli.clear();
        hargaJual.clear();
        stok.clear();
        kuotaSesi.clear();

        for (final doc in docs) {
          final d = doc.data();
          final nama = (d['nama'] as String?)?.trim();
          if (nama == null || nama.isEmpty) continue;
          daftarKategori.add(nama);
          kategoriDocIds[nama] = doc.id;
          hargaBeli[nama] = (d['hargaBeli'] as num?)?.toDouble() ?? 0.0;
          hargaJual[nama] = (d['hargaJual'] as num?)?.toDouble() ?? 0.0;
          stok[nama] = (d['stok'] as num?)?.toDouble() ?? 0.0;
          kuotaSesi[nama] = (d['kuotaSesi'] as num?)?.toDouble() ?? 15.0;
        }

        _categoriesReady = true;
        _updateLoadingState();
      },
      onError: _tanganiStreamError,
    );

    // 3. supplies (HANYA Admin & Petani — isolasi total dari Restoran + paginasi .limit)
    if (isAdmin || isPetani) {
      _pasangListenerSupplies(akun: akun, isAdmin: isAdmin);
    }

    // 4. orders (HANYA Admin & Restoran — isolasi total dari Petani + paginasi .limit)
    if (isAdmin || isRestoran) {
      _pasangListenerOrders(akun: akun, isAdmin: isAdmin);
    }

    // 5. intake_sessions (HANYA Admin & Petani — isolasi total dari Restoran)
    if (isAdmin || isPetani) {
      _sessionsSub = _db.collection('intake_sessions').snapshots().listen(
        (snap) {
          final items = snap.docs.map(IntakeSession.fromFirestore).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          intakeSessions
            ..clear()
            ..addAll(items);
          _sessionsReady = true;
          _updateLoadingState();
        },
        onError: _tanganiStreamError,
      );
    }

    notifyListeners();
  }

  void _pasangListenerSupplies({
    required AkunPengguna akun,
    required bool isAdmin,
  }) {
    _suppliesSub?.cancel();
    final Query<Map<String, dynamic>> supplyQuery = isAdmin
        ? _db
            .collection('supplies')
            .orderBy('createdAt', descending: true)
            .limit(suppliesLimit)
        : _db
            .collection('supplies')
            .where('petaniUid', isEqualTo: akun.id)
            .limit(suppliesLimit);

    _suppliesSub = supplyQuery.snapshots().listen(
      (snap) {
        hasMoreSupplies = snap.docs.length >= suppliesLimit;
        final items = snap.docs.map(Pasokan.fromFirestore).toList()
          ..sort((a, b) {
            final ta = a.createdAt ?? DateTime(2000);
            final tb = b.createdAt ?? DateTime(2000);
            final cmp = tb.compareTo(ta);
            if (cmp != 0) return cmp;
            return b.id.compareTo(a.id);
          });
        pasokan
          ..clear()
          ..addAll(items);
        _suppliesReady = true;
        _updateLoadingState();
      },
      onError: _tanganiStreamError,
    );
  }

  void _pasangListenerOrders({
    required AkunPengguna akun,
    required bool isAdmin,
  }) {
    _ordersSub?.cancel();
    final Query<Map<String, dynamic>> orderQuery = isAdmin
        ? _db
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .limit(ordersLimit)
        : _db
            .collection('orders')
            .where('restoranUid', isEqualTo: akun.id)
            .limit(ordersLimit);

    _ordersSub = orderQuery.snapshots().listen(
      (snap) {
        hasMoreOrders = snap.docs.length >= ordersLimit;
        final items = snap.docs.map(PesananRestoran.fromFirestore).toList()
          ..sort((a, b) {
            final ta = a.createdAt ?? DateTime(2000);
            final tb = b.createdAt ?? DateTime(2000);
            final cmp = tb.compareTo(ta);
            if (cmp != 0) return cmp;
            return b.id.compareTo(a.id);
          });
        pesanan
          ..clear()
          ..addAll(items);
        _ordersReady = true;
        _updateLoadingState();
      },
      onError: _tanganiStreamError,
    );
  }

  /// Menaikkan paginasi riwayat pasokan +20 secara dinamis.
  void muatLebihBanyakPasokan() {
    final akun = akunAktif;
    if (akun == null) return;
    suppliesLimit += 20;
    _pasangListenerSupplies(akun: akun, isAdmin: akun.peran == 'Admin');
    notifyListeners();
  }

  /// Menaikkan paginasi riwayat pesanan +20 secara dinamis.
  void muatLebihBanyakPesanan() {
    final akun = akunAktif;
    if (akun == null) return;
    ordersLimit += 20;
    _pasangListenerOrders(akun: akun, isAdmin: akun.peran == 'Admin');
    notifyListeners();
  }

  void _updateLoadingState() {
    firestoreError = null;
    if (_configReady &&
        _categoriesReady &&
        _suppliesReady &&
        _ordersReady &&
        _sessionsReady) {
      isLoadingFirestore = false;
    }
    notifyListeners();
  }

  void _tanganiStreamError(Object error) {
    debugPrint('Firestore stream error: $error');
    isLoadingFirestore = false;
    firestoreError =
        'Gagal memuat data real-time dari Firestore. Periksa koneksi internet Anda lalu coba lagi.';
    notifyListeners();
  }

  /// Memuat ulang seluruh stream Firestore (untuk RefreshIndicator & tombol Coba Lagi).
  Future<void> muatUlangFirestore() async {
    final akun = akunAktif;
    if (akun == null) return;
    mulaiSinkronisasiFirestore(akun);
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }

  void _batalkanSemuaListener() {
    _configSub?.cancel();
    _categoriesSub?.cancel();
    _suppliesSub?.cancel();
    _ordersSub?.cancel();
    _sessionsSub?.cancel();
    _configSub = null;
    _categoriesSub = null;
    _suppliesSub = null;
    _ordersSub = null;
    _sessionsSub = null;
  }

  void hentiSinkronisasiFirestore() {
    _batalkanSemuaListener();
    NotificationService.instance.hentikanListener();
    ChatService.instance.hentikanPantauUnread();
    _syncedUid = null;
    _syncedPeran = null;
    suppliesLimit = 20;
    ordersLimit = 20;
    hasMoreSupplies = false;
    hasMoreOrders = false;
    isLoadingFirestore = false;
    firestoreError = null;
    daftarKategori.clear();
    kategoriDocIds.clear();
    hargaBeli.clear();
    hargaJual.clear();
    stok.clear();
    kuotaSesi.clear();
    pasokan.clear();
    pesanan.clear();
    intakeSessions.clear();
  }

  Future<String?> perpanjangFlashStock(Duration durasi) async {
    try {
      final baru = DateTime.now().add(durasi);
      await _db.collection('settings').doc('app_config').set({
        'akhirSesiFlashStock': Timestamp.fromDate(baru),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      akhirSesiStok = baru;
      notifyListeners();
      NotificationService.instance.kirimNotifikasi(
        targetRole: 'Restoran',
        judul: 'Stok Lobster Segar Ready!',
        pesan:
            'Sesi Flash Stock Segar dibuka untuk ${durasi.inHours} jam ke depan. Cek Flash Stock sekarang!',
        tipe: 'stok',
      );
      return null;
    } catch (e) {
      return 'Gagal memperpanjang sesi Flash Stock: $e';
    }
  }

  Future<String?> perbaruiRadiusLayanan(double radiusKm) async {
    if (radiusKm < 1 || radiusKm > 500) {
      return 'Radius layanan harus antara 1 km hingga 500 km.';
    }
    try {
      final bersih = double.parse(radiusKm.toStringAsFixed(1));
      await _db.collection('settings').doc('app_config').set({
        'maxRadiusKm': bersih,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      maxRadiusKm = bersih;
      MediaLocationService.instance.setCachedConfig(
        AppLocationConfig(
          maxRadiusKm: maxRadiusKm,
          gudangAlamat: gudangAlamat,
          gudangKota: gudangKota,
          gudangLat: gudangLat,
          gudangLng: gudangLng,
        ),
      );
      notifyListeners();
      return null;
    } catch (e) {
      return 'Gagal menyimpan pengaturan radius: $e';
    }
  }

  // =====================================================
  // UTILITAS JARAK & PROFIL
  // =====================================================
  double hitungJarakKm(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }

  double _degToRad(double deg) => deg * (math.pi / 180.0);

  double jarakDariGudang(double latTujuan, double lngTujuan) {
    return hitungJarakKm(gudangLat, gudangLng, latTujuan, lngTujuan);
  }

  int estimasiMenit(double jarakKm) => math.max(5, (jarakKm * 3.5).round());

  String? perbaruiProfilAktif({
    required String nama,
    required String username,
    required String noHp,
    required String alamat,
    required String titikLokasi,
    String? kota,
    required double latitude,
    required double longitude,
    required int avatarColorIndex,
    String? photoUrl,
    String? passwordBaru,
  }) {
    final akun = akunAktif;
    if (akun == null) return 'Tidak ada akun aktif.';
    if (nama.trim().isEmpty || username.trim().isEmpty) {
      return 'Nama dan username wajib diisi.';
    }
    final userBersih =
        username.trim().toLowerCase().replaceAll('@', '').replaceAll(' ', '_');
    if (passwordBaru != null &&
        passwordBaru.trim().isNotEmpty &&
        passwordBaru.trim().length < 6) {
      return 'Password baru minimal 6 karakter.';
    }

    akun.perbaruiProfil(
      namaBaru: nama.trim(),
      usernameBaru: userBersih,
      noHpBaru: noHp.trim(),
      alamatBaru: alamat.trim(),
      titikLokasiBaru: titikLokasi.trim(),
      kotaBaru: kota,
      latBaru: latitude,
      lngBaru: longitude,
      avatarColorBaru: avatarColorIndex,
      photoUrlBaru: photoUrl,
      passwordBaru: passwordBaru,
    );

    notifyListeners();
    return null;
  }

  void logout() {
    akunAktif = null;
    hentiSinkronisasiFirestore();
    notifyListeners();
  }

  // =====================================================
  // 2. KATALOG UKURAN INCI, HARGA & STOK (FIRESTORE)
  // =====================================================
  final List<String> daftarKategori = [];
  final Map<String, String> kategoriDocIds = {};
  final Map<String, double> hargaBeli = {};
  final Map<String, double> hargaJual = {};
  final Map<String, double> stok = {};
  final Map<String, double> kuotaSesi = {};

  String _slugKategori(String nama) {
    final slug = nama
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return slug.isEmpty
        ? 'cat_${DateTime.now().millisecondsSinceEpoch}'
        : slug;
  }

  String _resolveCategoryDocId(String namaKategori) {
    return kategoriDocIds[namaKategori] ?? _slugKategori(namaKategori);
  }

  Future<String?> tambahKategoriBaru({
    required String namaKategori,
    required double beli,
    required double jual,
    required double stokAwal,
  }) async {
    final bersih = namaKategori.trim();
    if (bersih.isEmpty) return 'Nama ukuran/kategori wajib diisi.';
    if (daftarKategori.any((k) => k.toLowerCase() == bersih.toLowerCase())) {
      return 'Kategori "$bersih" sudah ada.';
    }
    if (beli < 0 || jual < 0 || stokAwal < 0) {
      return 'Harga dan stok tidak boleh negatif.';
    }

    try {
      final docId = _slugKategori(bersih);
      final stokFix = double.parse(stokAwal.toStringAsFixed(2));
      await _db.collection('categories').doc(docId).set({
        'nama': bersih,
        'hargaBeli': beli,
        'hargaJual': jual,
        'stok': stokFix,
        'kuotaSesi': math.max(15.0, stokFix * 1.4),
        'urutan': daftarKategori.length + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (stokFix > 0) {
        NotificationService.instance.kirimNotifikasi(
          targetRole: 'Restoran',
          judul: 'Stok Lobster Segar Ready!',
          pesan:
              '$bersih tersedia ${stokFix.toStringAsFixed(1)} kg. Cek Flash Stock sekarang!',
          tipe: 'stok',
        );
      }
      return null;
    } catch (e) {
      return 'Gagal menambahkan kategori ke Firestore: $e';
    }
  }

  Future<String?> editKategori({
    required String kategoriLama,
    required String namaBaru,
    required double beli,
    required double jual,
    required double stokBaru,
  }) async {
    final bersih = namaBaru.trim();
    if (bersih.isEmpty) return 'Nama kategori wajib diisi.';
    if (beli < 0 || jual < 0 || stokBaru < 0) {
      return 'Harga dan stok tidak boleh negatif.';
    }
    if (!daftarKategori.contains(kategoriLama)) {
      return 'Kategori tidak ditemukan.';
    }

    final bentrok = daftarKategori.any(
      (k) => k != kategoriLama && k.toLowerCase() == bersih.toLowerCase(),
    );
    if (bentrok) return 'Kategori "$bersih" sudah ada.';

    try {
      final docId = _resolveCategoryDocId(kategoriLama);
      final stokFix = double.parse(stokBaru.toStringAsFixed(2));
      final kuotaLama = kuotaSesi[kategoriLama] ?? 20.0;

      final stokLama = stok[kategoriLama] ?? 0.0;
      await _db.collection('categories').doc(docId).update({
        'nama': bersih,
        'hargaBeli': beli,
        'hargaJual': jual,
        'stok': stokFix,
        'kuotaSesi': math.max(kuotaLama, stokFix),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (stokFix > stokLama) {
        NotificationService.instance.kirimNotifikasi(
          targetRole: 'Restoran',
          judul: 'Stok Lobster Segar Ready!',
          pesan:
              'Restock $bersih sekarang ${stokFix.toStringAsFixed(1)} kg. Cek Flash Stock sekarang!',
          tipe: 'stok',
        );
      }
      return null;
    } catch (e) {
      return 'Gagal memperbarui kategori di Firestore: $e';
    }
  }

  Future<String?> hapusKategori(String kategori) async {
    if (daftarKategori.length <= 1) {
      return 'Minimal harus ada 1 kategori produk aktif.';
    }
    try {
      final docId = _resolveCategoryDocId(kategori);
      await _db.collection('categories').doc(docId).delete();
      return null;
    } catch (e) {
      return 'Gagal menghapus kategori dari Firestore: $e';
    }
  }

  // =====================================================
  // 2B. SESI PENERIMAAN PANEN ADMIN (`intake_sessions`)
  // =====================================================
  final List<IntakeSession> intakeSessions = [];

  List<IntakeSession> get sesiPenerimaanAktif =>
      intakeSessions.where((s) => s.masihAktif).toList();

  Future<String?> bukaSesiPenerimaan({
    required String judul,
    required String lokasi,
    required double latitude,
    required double longitude,
    required double targetKuotaKg,
    required double danaTampung,
    required Duration durasi,
  }) async {
    if (judul.trim().isEmpty) return 'Judul sesi penerimaan wajib diisi.';
    if (targetKuotaKg <= 0) return 'Target kuota panen harus lebih dari 0 kg.';
    if (danaTampung < 0) return 'Estimasi dana tampung tidak boleh negatif.';

    try {
      final docRef = _db.collection('intake_sessions').doc();
      final sesi = IntakeSession(
        id: docRef.id,
        judul: judul.trim(),
        lokasi: lokasi.trim().isEmpty ? gudangAlamat : lokasi.trim(),
        latitude: latitude,
        longitude: longitude,
        targetKuotaKg: double.parse(targetKuotaKg.toStringAsFixed(2)),
        terisiKg: 0.0,
        danaTampung: danaTampung,
        status: 'Aktif',
        bukaHingga: DateTime.now().add(durasi),
        createdAt: DateTime.now(),
      );
      await docRef.set(sesi.toMap(isNew: true));
      NotificationService.instance.kirimNotifikasi(
        targetRole: 'Petani',
        judul: 'Sesi Penerimaan Dibuka!',
        pesan:
            'Sesi Penerimaan Dibuka: ${sesi.judul} • Kuota ${sesi.targetKuotaKg.toStringAsFixed(0)} kg.',
        tipe: 'sesi',
      );
      return null;
    } catch (e) {
      return 'Gagal membuka sesi penerimaan di Firestore: $e';
    }
  }

  Future<String?> tutupSesiPenerimaan(String sessionId) async {
    try {
      await _db.collection('intake_sessions').doc(sessionId).update({
        'status': 'Tutup',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return null;
    } catch (e) {
      return 'Gagal menutup sesi penerimaan: $e';
    }
  }

  // =====================================================
  // 3. DATA PASOKAN PETANI (`supplies` + TRANSACTION)
  // =====================================================
  final List<Pasokan> pasokan = [];

  Future<String?> tambahPasokan(Pasokan data) async {
    try {
      final docRef = _db.collection('supplies').doc();
      final withIds = Pasokan(
        id: data.id,
        docId: docRef.id,
        petaniUid: data.petaniUid ?? akunAktif?.id,
        sessionId: data.sessionId,
        sessionJudul: data.sessionJudul,
        createdAt: DateTime.now(),
        namaPetani: data.namaPetani,
        kategori: data.kategori,
        jumlah: double.parse(data.jumlah.toStringAsFixed(2)),
        kondisi: data.kondisi,
        tanggal: data.tanggal,
        status: 'Menunggu',
        catatan: data.catatan,
        fotoProdukUrl: data.fotoProdukUrl,
        siapkanWadah: data.siapkanWadah,
        jenisWadah: data.jenisWadah,
        lokasiPetani: data.lokasiPetani,
        latitude: data.latitude,
        longitude: data.longitude,
        metodePencairan: data.metodePencairan,
        rekeningTujuan: data.rekeningTujuan,
        danaDicairkan: false,
      );
      await docRef.set(withIds.toMap(isNew: true));
      NotificationService.instance.kirimNotifikasi(
        targetRole: 'Admin',
        judul: 'Setoran Panen Baru',
        pesan:
            '${withIds.namaPetani} mengajukan panen ${withIds.kategori} (${withIds.jumlah.toStringAsFixed(1)} kg).',
        tipe: 'panen',
      );
      return null;
    } catch (e) {
      return 'Gagal mengirim setoran panen ke Firestore: $e';
    }
  }

  Future<String?> editPasokan({
    required Pasokan item,
    required String namaPetani,
    required String kategori,
    required double jumlah,
    required String kondisi,
    String? catatan,
    String? fotoProdukUrl,
    bool? siapkanWadah,
    String? jenisWadah,
    String? metodePencairan,
    String? rekeningTujuan,
    String? lokasiPetani,
    double? latitude,
    double? longitude,
  }) async {
    if (item.status != 'Menunggu') {
      return 'Pasokan yang sudah diproses tidak dapat diubah.';
    }
    if (namaPetani.trim().isEmpty || jumlah <= 0) {
      return 'Nama dan jumlah berat harus diisi dengan benar.';
    }
    try {
      await _db.collection('supplies').doc(item.docId).update({
        'namaPetani': namaPetani.trim(),
        'kategori': kategori,
        'jumlah': double.parse(jumlah.toStringAsFixed(2)),
        'kondisi': kondisi,
        'catatan': (catatan != null && catatan.trim().isNotEmpty)
            ? catatan.trim()
            : null,
        'fotoProdukUrl':
            (fotoProdukUrl != null && fotoProdukUrl.trim().isNotEmpty)
                ? fotoProdukUrl.trim()
                : null,
        'siapkanWadah': ?siapkanWadah,
        if (siapkanWadah != null)
          'jenisWadah': siapkanWadah ? jenisWadah : null,
        'metodePencairan': ?metodePencairan,
        if (rekeningTujuan != null)
          'rekeningTujuan': rekeningTujuan.trim().isEmpty
              ? null
              : rekeningTujuan.trim(),
        'lokasiPetani': ?lokasiPetani,
        'latitude': ?latitude,
        'longitude': ?longitude,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return null;
    } catch (e) {
      return 'Gagal memperbarui pengajuan panen: $e';
    }
  }

  /// ACC & Timbang panen petani menggunakan Firestore Transaction atomik:
  /// - Tambah stok pada `categories/{catDocId}`
  /// - Update status & berat diterima pada `supplies/{docId}`
  /// - Jika terhubung ke `intake_sessions/{sessionId}`, tambah `terisiKg` & ubah status jadi `'Penuh'` bila penuh.
  Future<String?> terimaPasokan(Pasokan data, double berat) async {
    final beratFix = double.parse(berat.toStringAsFixed(2));
    if (beratFix <= 0 || beratFix > data.jumlah) {
      return 'Berat harus > 0 dan maksimal ${data.jumlah} kg.';
    }

    try {
      final supplyRef = _db.collection('supplies').doc(data.docId);
      final catDocId = _resolveCategoryDocId(data.kategori);
      final catRef = _db.collection('categories').doc(catDocId);
      final sessionRef =
          (data.sessionId != null && data.sessionId!.trim().isNotEmpty)
              ? _db.collection('intake_sessions').doc(data.sessionId!.trim())
              : null;

      await _db.runTransaction((tx) async {
        // 1. Semua READ terlebih dahulu (aturan wajib Firestore Transaction)
        final supplySnap = await tx.get(supplyRef);
        if (!supplySnap.exists) {
          throw Exception('Data pasokan tidak ditemukan.');
        }
        final supplyData = supplySnap.data()!;
        if ((supplyData['status'] as String?) != 'Menunggu') {
          throw Exception('Pasokan ini sudah diproses sebelumnya.');
        }

        final catSnap = await tx.get(catRef);
        final sessionSnap =
            sessionRef != null ? await tx.get(sessionRef) : null;

        final hargaBeliSekarang = catSnap.exists
            ? ((catSnap.data()?['hargaBeli'] as num?)?.toDouble() ??
                (hargaBeli[data.kategori] ?? 0.0))
            : (hargaBeli[data.kategori] ?? 0.0);

        final stokSekarang = catSnap.exists
            ? ((catSnap.data()?['stok'] as num?)?.toDouble() ?? 0.0)
            : 0.0;
        final kuotaSekarang = catSnap.exists
            ? ((catSnap.data()?['kuotaSesi'] as num?)?.toDouble() ?? 15.0)
            : 15.0;

        final stokBaru =
            double.parse((stokSekarang + beratFix).toStringAsFixed(2));
        final kuotaBaru = math.max(kuotaSekarang, stokBaru);

        // 2. Semua WRITE setelah READ selesai
        if (catSnap.exists) {
          tx.update(catRef, {
            'stok': stokBaru,
            'kuotaSesi': kuotaBaru,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          tx.set(catRef, {
            'nama': data.kategori,
            'hargaBeli': hargaBeliSekarang,
            'hargaJual': hargaJual[data.kategori] ?? (hargaBeliSekarang * 1.3),
            'stok': stokBaru,
            'kuotaSesi': kuotaBaru,
            'urutan': daftarKategori.length + 1,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        tx.update(supplyRef, {
          'status': 'Diterima',
          'beratDiterima': beratFix,
          'hargaBeliSaatTerima': hargaBeliSekarang,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        if (sessionRef != null && sessionSnap != null && sessionSnap.exists) {
          final sData = sessionSnap.data()!;
          final targetKg =
              (sData['targetKuotaKg'] as num?)?.toDouble() ?? 0.0;
          final terisiLama = (sData['terisiKg'] as num?)?.toDouble() ?? 0.0;
          final terisiBaru =
              double.parse((terisiLama + beratFix).toStringAsFixed(2));
          final statusLama = (sData['status'] as String?) ?? 'Aktif';
          final statusBaru =
              (targetKg > 0 && terisiBaru >= targetKg) ? 'Penuh' : statusLama;

          tx.update(sessionRef, {
            'terisiKg': terisiBaru,
            'status': statusBaru,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      });

      NotificationService.instance.kirimNotifikasi(
        targetUid: data.petaniUid,
        judul: 'Setoran Panen Diterima!',
        pesan:
            'Panen ${data.kategori} Anda diterima ${beratFix.toStringAsFixed(1)} kg oleh gudang SaungLobster.',
        tipe: 'panen',
      );

      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> tolakPasokan(Pasokan data) async {
    if (data.status != 'Menunggu') {
      return 'Pasokan ini sudah diproses sebelumnya.';
    }
    try {
      await _db.collection('supplies').doc(data.docId).update({
        'status': 'Ditolak',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      NotificationService.instance.kirimNotifikasi(
        targetUid: data.petaniUid,
        judul: 'Pengajuan Panen Ditolak',
        pesan:
            'Pengajuan panen ${data.kategori} (#PSK-${data.id}) belum dapat diterima saat ini.',
        tipe: 'panen',
      );
      return null;
    } catch (e) {
      return 'Gagal menolak pasokan: $e';
    }
  }

  Future<String?> cairkanDanaPetani(Pasokan data, bool cair) async {
    if (data.status != 'Diterima') {
      return 'Hanya setoran berstatus Diterima yang bisa dicairkan.';
    }
    try {
      await _db.collection('supplies').doc(data.docId).update({
        'danaDicairkan': cair,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (cair) {
        NotificationService.instance.kirimNotifikasi(
          targetUid: data.petaniUid,
          judul: 'Dana Panen Dicairkan!',
          pesan:
              'Dana ${formatRupiah(data.totalBayar)} untuk #PSK-${data.id} telah dicairkan via ${data.metodePencairan}.',
          tipe: 'dana',
        );
      }
      return null;
    } catch (e) {
      return 'Gagal memperbarui status pencairan dana: $e';
    }
  }

  Future<String?> simpanBuktiCair(
    Pasokan data,
    String? buktiCairUrl, {
    bool tandaiCair = false,
  }) async {
    try {
      final updateMap = <String, dynamic>{
        'buktiCairUrl':
            (buktiCairUrl != null && buktiCairUrl.trim().isNotEmpty)
                ? buktiCairUrl.trim()
                : null,
        if (tandaiCair) 'danaDicairkan': true,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await _db.collection('supplies').doc(data.docId).update(updateMap);
      if (buktiCairUrl != null && buktiCairUrl.trim().isNotEmpty) {
        NotificationService.instance.kirimNotifikasi(
          targetUid: data.petaniUid,
          judul: 'Bukti Pencairan Dana Tersedia',
          pesan:
              'Admin telah mengunggah bukti transfer pencairan untuk #PSK-${data.id}.',
          tipe: 'dana',
        );
      }
      return null;
    } catch (e) {
      return 'Gagal menyimpan bukti pencairan dana: $e';
    }
  }

  Future<String?> hapusPasokan(Pasokan target) async {
    try {
      final supplyRef = _db.collection('supplies').doc(target.docId);
      final catRef =
          _db.collection('categories').doc(_resolveCategoryDocId(target.kategori));
      final sessionRef =
          (target.sessionId != null && target.sessionId!.trim().isNotEmpty)
              ? _db.collection('intake_sessions').doc(target.sessionId!.trim())
              : null;

      await _db.runTransaction((tx) async {
        final supplySnap = await tx.get(supplyRef);
        if (!supplySnap.exists) return;

        final sData = supplySnap.data()!;
        final status = (sData['status'] as String?) ?? 'Menunggu';
        final beratDiterima =
            (sData['beratDiterima'] as num?)?.toDouble() ?? 0.0;

        final catSnap =
            status == 'Diterima' ? await tx.get(catRef) : null;
        final sessionSnap = (status == 'Diterima' && sessionRef != null)
            ? await tx.get(sessionRef)
            : null;

        if (status == 'Diterima' && catSnap != null && catSnap.exists) {
          final stokSekarang =
              (catSnap.data()?['stok'] as num?)?.toDouble() ?? 0.0;
          final sisa = math.max(0.0, stokSekarang - beratDiterima);
          tx.update(catRef, {
            'stok': double.parse(sisa.toStringAsFixed(2)),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        if (status == 'Diterima' &&
            sessionRef != null &&
            sessionSnap != null &&
            sessionSnap.exists) {
          final terisiLama =
              (sessionSnap.data()?['terisiKg'] as num?)?.toDouble() ?? 0.0;
          final terisiBaru = math.max(0.0, terisiLama - beratDiterima);
          tx.update(sessionRef, {
            'terisiKg': double.parse(terisiBaru.toStringAsFixed(2)),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        tx.delete(supplyRef);
      });
      return null;
    } catch (e) {
      return 'Gagal menghapus data pasokan: $e';
    }
  }

  // =====================================================
  // 4. DATA PESANAN RESTORAN (`orders` + TRANSACTION)
  // =====================================================
  final List<PesananRestoran> pesanan = [];

  /// Membuat pesanan baru + potong stok pada `categories` secara atomik via `runTransaction`.
  Future<String?> tambahPesanan({
    required String namaRestoran,
    required String noHp,
    required String alamat,
    required String kategori,
    required double beratKg,
    required double hargaJualPerKg,
    bool isLunas = false,
    String? catatan,
    String kondisiOrder = 'Lobster Hidup',
    String jenisKemasan = 'Kardus',
    String metodePembayaran = 'Transfer Bank (BCA / Mandiri)',
    double? latitude,
    double? longitude,
    String? restoranUid,
  }) async {
    if (namaRestoran.trim().isEmpty) return 'Nama restoran wajib diisi.';
    final beratFix = double.parse(beratKg.toStringAsFixed(2));
    if (beratFix <= 0 || hargaJualPerKg <= 0) {
      return 'Berat pesanan dan harga jual harus lebih dari 0.';
    }

    try {
      final catDocId = _resolveCategoryDocId(kategori);
      final catRef = _db.collection('categories').doc(catDocId);
      final orderRef = _db.collection('orders').doc();
      final biayaPack = tarifKemasan[jenisKemasan] ?? 0;

      await _db.runTransaction((tx) async {
        final catSnap = await tx.get(catRef);
        if (!catSnap.exists) {
          throw Exception('Kategori "$kategori" tidak ditemukan di katalog.');
        }

        final catData = catSnap.data()!;
        final stokTersedia = (catData['stok'] as num?)?.toDouble() ?? 0.0;
        if (beratFix > stokTersedia) {
          throw Exception(
            'Stok tidak mencukupi! Sisa $kategori hanya ${stokTersedia.toStringAsFixed(1)} kg.',
          );
        }

        final modalHpp = (catData['hargaBeli'] as num?)?.toDouble() ?? 0.0;
        final stokBaru =
            double.parse((stokTersedia - beratFix).toStringAsFixed(2));

        tx.update(catRef, {
          'stok': stokBaru,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        final isTempo = metodePembayaran.toLowerCase().contains('tempo');
        final orderBaru = PesananRestoran(
          id: DateTime.now().microsecondsSinceEpoch % 100000,
          docId: orderRef.id,
          restoranUid: restoranUid ??
              (akunAktif?.peran == 'Restoran' ? akunAktif?.id : null),
          createdAt: DateTime.now(),
          namaRestoran: namaRestoran.trim(),
          noHp: noHp.trim().isEmpty ? '-' : noHp.trim(),
          alamat: alamat.trim().isEmpty ? '-' : alamat.trim(),
          kategori: kategori,
          beratKg: beratFix,
          hargaJualPerKg: hargaJualPerKg,
          hargaBeliModalPerKg: modalHpp,
          tanggal: DateTime.now().toString().substring(0, 10),
          statusKirim: 'Disortir',
          isLunas: isLunas,
          catatan: (catatan != null && catatan.trim().isNotEmpty)
              ? catatan.trim()
              : null,
          kondisiOrder: kondisiOrder,
          jenisKemasan: jenisKemasan,
          biayaKemasan: biayaPack,
          garansiHidup: kondisiOrder == 'Lobster Hidup',
          metodePembayaran: metodePembayaran,
          latitude: latitude ?? -6.8588,
          longitude: longitude ?? 107.4792,
          jatuhTempo:
              isTempo ? DateTime.now().add(const Duration(days: 7)) : null,
        );

        tx.set(orderRef, orderBaru.toMap(isNew: true));
      });

      if (akunAktif?.peran != 'Admin') {
        NotificationService.instance.kirimNotifikasi(
          targetRole: 'Admin',
          judul: 'Pesanan Restoran Baru!',
          pesan:
              '${namaRestoran.trim()} memesan $kategori (${beratFix.toStringAsFixed(1)} kg) via $metodePembayaran.',
          tipe: 'order',
        );
      }

      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  /// Mengubah pesanan + penyesuaian stok atomik pada `categories` via `runTransaction`.
  Future<String?> editPesanan({
    required PesananRestoran orderLama,
    required String namaRestoran,
    required String noHp,
    required String alamat,
    required String kategori,
    required double beratKg,
    required double hargaJualPerKg,
    String? catatan,
    String? kondisiOrder,
    String? jenisKemasan,
    String? metodePembayaran,
    double? latitude,
    double? longitude,
  }) async {
    if (namaRestoran.trim().isEmpty) return 'Nama restoran wajib diisi.';
    final beratFix = double.parse(beratKg.toStringAsFixed(2));
    if (beratFix <= 0 || hargaJualPerKg <= 0) {
      return 'Berat dan harga jual harus lebih dari 0.';
    }

    try {
      final orderRef = _db.collection('orders').doc(orderLama.docId);
      final oldCatRef = _db
          .collection('categories')
          .doc(_resolveCategoryDocId(orderLama.kategori));
      final newCatRef =
          _db.collection('categories').doc(_resolveCategoryDocId(kategori));
      final samaKategori = oldCatRef.id == newCatRef.id;

      await _db.runTransaction((tx) async {
        final orderSnap = await tx.get(orderRef);
        if (!orderSnap.exists) {
          throw Exception('Data pesanan tidak ditemukan.');
        }

        final oData = orderSnap.data()!;
        final beratLama = (oData['beratKg'] as num?)?.toDouble() ?? 0.0;
        final oldCatSnap = await tx.get(oldCatRef);
        final newCatSnap = samaKategori ? oldCatSnap : await tx.get(newCatRef);

        if (!newCatSnap.exists) {
          throw Exception('Kategori "$kategori" tidak ditemukan.');
        }

        final stokBaruCatSaatIni =
            (newCatSnap.data()?['stok'] as num?)?.toDouble() ?? 0.0;
        final stokEfektif =
            samaKategori ? (stokBaruCatSaatIni + beratLama) : stokBaruCatSaatIni;

        if (beratFix > stokEfektif) {
          throw Exception(
            'Stok tidak mencukupi! Maksimal $kategori: ${stokEfektif.toStringAsFixed(1)} kg.',
          );
        }

        final modalHppBaru =
            (newCatSnap.data()?['hargaBeli'] as num?)?.toDouble() ??
                orderLama.hargaBeliModalPerKg;

        if (samaKategori) {
          tx.update(newCatRef, {
            'stok': double.parse((stokEfektif - beratFix).toStringAsFixed(2)),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          if (oldCatSnap.exists) {
            final stokOld =
                (oldCatSnap.data()?['stok'] as num?)?.toDouble() ?? 0.0;
            tx.update(oldCatRef, {
              'stok': double.parse((stokOld + beratLama).toStringAsFixed(2)),
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
          tx.update(newCatRef, {
            'stok': double.parse(
              (stokBaruCatSaatIni - beratFix).toStringAsFixed(2),
            ),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        final kemasanFinal = jenisKemasan ?? orderLama.jenisKemasan;
        final kondisiFinal = kondisiOrder ?? orderLama.kondisiOrder;

        tx.update(orderRef, {
          'namaRestoran': namaRestoran.trim(),
          'noHp': noHp.trim().isEmpty ? '-' : noHp.trim(),
          'alamat': alamat.trim().isEmpty ? '-' : alamat.trim(),
          'kategori': kategori,
          'beratKg': beratFix,
          'hargaJualPerKg': hargaJualPerKg,
          'hargaBeliModalPerKg': modalHppBaru,
          'catatan': (catatan != null && catatan.trim().isNotEmpty)
              ? catatan.trim()
              : null,
          'kondisiOrder': kondisiFinal,
          'jenisKemasan': kemasanFinal,
          'biayaKemasan': tarifKemasan[kemasanFinal] ?? 0,
          'garansiHidup': kondisiFinal == 'Lobster Hidup',
          'metodePembayaran': ?metodePembayaran,
          'latitude': ?latitude,
          'longitude': ?longitude,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  /// Menghapus / membatalkan pesanan + mengembalikan stok atomik bila belum Selesai.
  Future<String?> hapusPesanan(PesananRestoran target) async {
    try {
      final orderRef = _db.collection('orders').doc(target.docId);
      final catRef = _db
          .collection('categories')
          .doc(_resolveCategoryDocId(target.kategori));

      await _db.runTransaction((tx) async {
        final orderSnap = await tx.get(orderRef);
        if (!orderSnap.exists) return;

        final oData = orderSnap.data()!;
        final statusKirim = (oData['statusKirim'] as String?) ?? 'Disortir';
        final beratKg = (oData['beratKg'] as num?)?.toDouble() ?? 0.0;

        final catSnap =
            statusKirim != 'Selesai' ? await tx.get(catRef) : null;

        if (statusKirim != 'Selesai' && catSnap != null && catSnap.exists) {
          final stokSekarang =
              (catSnap.data()?['stok'] as num?)?.toDouble() ?? 0.0;
          tx.update(catRef, {
            'stok': double.parse((stokSekarang + beratKg).toStringAsFixed(2)),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        tx.delete(orderRef);
      });

      return null;
    } catch (e) {
      return 'Gagal membatalkan/menghapus pesanan: $e';
    }
  }

  Future<String?> ubahStatusKirim(
    PesananRestoran order,
    String statusBaru,
  ) async {
    try {
      await _db.collection('orders').doc(order.docId).update({
        'statusKirim': statusBaru,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      NotificationService.instance.kirimNotifikasi(
        targetUid: order.restoranUid,
        judul: 'Status Pesanan: $statusBaru',
        pesan:
            'Pesanan #ORD-${order.id} (${order.kategori} ${order.beratKg.toStringAsFixed(1)} kg) kini berstatus "$statusBaru".',
        tipe: 'order',
      );
      return null;
    } catch (e) {
      return 'Gagal memperbarui status pengiriman: $e';
    }
  }

  Future<String?> ubahStatusLunas(PesananRestoran order, bool lunas) async {
    try {
      await _db.collection('orders').doc(order.docId).update({
        'isLunas': lunas,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (lunas) {
        NotificationService.instance.kirimNotifikasi(
          targetUid: order.restoranUid,
          judul: 'Pembayaran Terverifikasi Lunas',
          pesan:
              'Pembayaran pesanan #ORD-${order.id} sebesar ${formatRupiah(order.totalHarga)} telah ditandai LUNAS.',
          tipe: 'dana',
        );
      }
      return null;
    } catch (e) {
      return 'Gagal memperbarui status pembayaran: $e';
    }
  }

  Future<String?> simpanBuktiBayar(
    PesananRestoran order,
    String? buktiBayarUrl,
  ) async {
    try {
      await _db.collection('orders').doc(order.docId).update({
        'buktiBayarUrl':
            (buktiBayarUrl != null && buktiBayarUrl.trim().isNotEmpty)
                ? buktiBayarUrl.trim()
                : null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (buktiBayarUrl != null && buktiBayarUrl.trim().isNotEmpty) {
        NotificationService.instance.kirimNotifikasi(
          targetRole: 'Admin',
          judul: 'Bukti Pembayaran Diunggah',
          pesan:
              '${order.namaRestoran} mengunggah bukti bayar untuk pesanan #ORD-${order.id}.',
          tipe: 'dana',
        );
      }
      return null;
    } catch (e) {
      return 'Gagal menyimpan bukti pembayaran: $e';
    }
  }

  /// Konfirmasi pesanan diterima sehat oleh Restoran -> Selesai + simpan `konfirmasiTerimaAt` + notif Admin.
  Future<String?> konfirmasiTerimaPesanan(PesananRestoran order) async {
    try {
      await _db.collection('orders').doc(order.docId).update({
        'statusKirim': 'Selesai',
        'konfirmasiTerimaAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      NotificationService.instance.kirimNotifikasi(
        targetRole: 'Admin',
        judul: 'Pesanan Diterima (Sehat)',
        pesan:
            '${order.namaRestoran} mengonfirmasi pesanan #ORD-${order.id} diterima dalam kondisi sehat.',
        tipe: 'order',
      );
      return null;
    } catch (e) {
      return 'Gagal mengonfirmasi penerimaan pesanan: $e';
    }
  }

  /// Pengajuan Klaim Garansi Hidup (DoA) oleh Restoran dengan wajib foto Base64.
  Future<String?> ajukanKlaimDoa({
    required PesananRestoran order,
    required double beratMatiKg,
    required String catatan,
    required String fotoDoaUrl,
  }) async {
    if (beratMatiKg <= 0 || beratMatiKg > order.beratKg) {
      return 'Berat lobster mati harus > 0 dan maksimal ${order.beratKg.toStringAsFixed(1)} kg.';
    }
    if (fotoDoaUrl.trim().isEmpty) {
      return 'Foto bukti klaim Garansi Hidup (DoA) wajib dilampirkan.';
    }
    try {
      await _db.collection('orders').doc(order.docId).update({
        'beratMatiKg': double.parse(beratMatiKg.toStringAsFixed(2)),
        'catatanDoa': catatan.trim().isEmpty
            ? 'Klaim Garansi Hidup (DoA)'
            : catatan.trim(),
        'fotoDoaUrl': fotoDoaUrl.trim(),
        'statusKlaimDoa': 'Diajukan',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      NotificationService.instance.kirimNotifikasi(
        targetRole: 'Admin',
        judul: 'Klaim Garansi Hidup (DoA)',
        pesan:
            '${order.namaRestoran} mengajukan klaim DoA (${beratMatiKg.toStringAsFixed(1)} kg) pada #ORD-${order.id}.',
        tipe: 'order',
      );
      return null;
    } catch (e) {
      return 'Gagal mengajukan klaim Garansi Hidup: $e';
    }
  }

  /// Tinjauan Admin untuk menyetujui atau menolak Klaim Garansi Hidup (DoA).
  Future<String?> prosesKlaimDoa(
    PesananRestoran order, {
    required bool disetujui,
  }) async {
    try {
      final statusBaru = disetujui ? 'Disetujui' : 'Ditolak';
      await _db.collection('orders').doc(order.docId).update({
        'statusKlaimDoa': statusBaru,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      NotificationService.instance.kirimNotifikasi(
        targetUid: order.restoranUid,
        judul: disetujui
            ? 'Klaim Garansi Hidup Disetujui'
            : 'Klaim Garansi Hidup Ditolak',
        pesan: disetujui
            ? 'Klaim DoA pada #ORD-${order.id} telah disetujui Admin SaungLobster.'
            : 'Klaim DoA pada #ORD-${order.id} belum dapat disetujui. Hubungi Admin untuk detail.',
        tipe: 'order',
      );
      return null;
    } catch (e) {
      return 'Gagal memproses klaim DoA: $e';
    }
  }

  // =====================================================
  // 5. PENCARIAN, FILTER & ANALITIK KEUNTUNGAN (3 ROLE)
  // =====================================================
  Set<String> get daftarMitraPetaniUnik =>
      pasokan.map((p) => p.namaPetani).toSet();

  Set<String> get daftarMitraRestoranUnik =>
      pesanan.map((o) => o.namaRestoran).toSet();

  List<Pasokan> cariPasokan({
    String kataKunci = '',
    String? filterStatus,
    String? hanyaPetani,
    String? hanyaPetaniUid,
  }) {
    final q = kataKunci.trim().toLowerCase();
    return pasokan.where((p) {
      final cocokPetani = (hanyaPetani == null && hanyaPetaniUid == null) ||
          (hanyaPetaniUid != null && p.petaniUid == hanyaPetaniUid) ||
          (hanyaPetani != null &&
              p.namaPetani.toLowerCase() == hanyaPetani.toLowerCase());
      final cocokTeks = q.isEmpty ||
          p.namaPetani.toLowerCase().contains(q) ||
          p.kategori.toLowerCase().contains(q) ||
          p.lokasiPetani.toLowerCase().contains(q);
      final cocokStatus = filterStatus == null || p.status == filterStatus;
      return cocokPetani && cocokTeks && cocokStatus;
    }).toList();
  }

  List<PesananRestoran> cariPesanan({
    String kataKunci = '',
    String? filterStatus,
    bool hanyaBelumLunas = false,
    String? hanyaRestoran,
    String? hanyaRestoranUid,
  }) {
    final q = kataKunci.trim().toLowerCase();
    return pesanan.where((o) {
      final cocokResto = (hanyaRestoran == null && hanyaRestoranUid == null) ||
          (hanyaRestoranUid != null && o.restoranUid == hanyaRestoranUid) ||
          (hanyaRestoran != null &&
              o.namaRestoran.toLowerCase() == hanyaRestoran.toLowerCase());
      final cocokTeks = q.isEmpty ||
          o.namaRestoran.toLowerCase().contains(q) ||
          o.kategori.toLowerCase().contains(q) ||
          o.alamat.toLowerCase().contains(q);
      final cocokStatus =
          filterStatus == null || o.statusKirim == filterStatus;
      final cocokLunas = !hanyaBelumLunas || !o.isLunas;
      return cocokResto && cocokTeks && cocokStatus && cocokLunas;
    }).toList();
  }

  // Ringkasan Stok & Omzet (Real-Time Firestore)
  double get totalStok => stok.values.fold(0, (a, b) => a + b);

  double get totalNilaiStok {
    double total = 0;
    for (final k in daftarKategori) {
      total += (stok[k] ?? 0) * (hargaBeli[k] ?? 0);
    }
    return total;
  }

  double get totalPembelian => pasokan
      .where((p) => p.status == 'Diterima')
      .fold(0, (acc, p) => acc + p.totalBayar);

  double get totalPenjualan =>
      pesanan.fold(0, (acc, o) => acc + o.totalHarga);

  double get totalModalTerjual =>
      pesanan.fold(0, (acc, o) => acc + o.modalProduk);

  double get labaKotorPenjualan =>
      pesanan.fold(0, (acc, o) => acc + o.labaOrder);

  double get labaTerealisasi => pesanan
      .where((o) => o.isLunas)
      .fold(0, (acc, o) => acc + o.labaOrder);

  double get potensiLabaTempo => pesanan
      .where((o) => !o.isLunas)
      .fold(0, (acc, o) => acc + o.labaOrder);

  double get persenMarginLaba {
    final omzetProduk = pesanan.fold(0.0, (s, o) => s + o.subtotalProduk);
    if (omzetProduk <= 0) return 0;
    return (labaKotorPenjualan / omzetProduk) * 100;
  }

  double get totalKewajibanPetani => pasokan
      .where((p) => p.status == 'Diterima' && !p.danaDicairkan)
      .fold(0, (acc, p) => acc + p.totalBayar);

  int get jumlahMenungguCairPetani =>
      pasokan.where((p) => p.status == 'Diterima' && !p.danaDicairkan).length;

  double get estimasiMargin => labaKotorPenjualan;

  int get jumlahMenunggu =>
      pasokan.where((p) => p.status == 'Menunggu').length;

  int get jumlahPesananAktif =>
      pesanan.where((o) => o.statusKirim != 'Selesai').length;

  Map<String, double> get analitikStokPerKategori {
    return {for (final k in daftarKategori) k: stok[k] ?? 0};
  }

  List<String> get kategoriStokMenipis =>
      daftarKategori.where((k) => (stok[k] ?? 0) <= 8.0).toList();

  double get totalPiutangTempo => pesanan
      .where((o) => !o.isLunas)
      .fold(0, (acc, o) => acc + o.totalHarga);

  int get jumlahOrderTempo => pesanan.where((o) => !o.isLunas).length;

  double get rasioPelunasan {
    if (totalPenjualan <= 0) return 1.0;
    final sudahLunas = totalPenjualan - totalPiutangTempo;
    return (sudahLunas / totalPenjualan).clamp(0.0, 1.0);
  }

  Map<String, dynamic> analitikPetani(String namaPetani, {String? uid}) {
    final milik = cariPasokan(
      hanyaPetani: namaPetani,
      hanyaPetaniUid: uid ?? akunAktif?.id,
    );
    final diterima = milik.where((p) => p.status == 'Diterima').toList();
    final menunggu = milik.where((p) => p.status == 'Menunggu').toList();

    final double totalKgDiterima =
        diterima.fold(0, (acc, p) => acc + p.beratDiterima);
    final double totalPendapatan =
        diterima.fold(0, (acc, p) => acc + p.totalBayar);
    final double danaSudahCair = diterima
        .where((p) => p.danaDicairkan)
        .fold(0, (acc, p) => acc + p.totalBayar);
    final double danaMenungguCair = diterima
        .where((p) => !p.danaDicairkan)
        .fold(0, (acc, p) => acc + p.totalBayar);

    final Map<String, double> perKategori = {
      for (final k in daftarKategori) k: 0,
    };
    for (final p in diterima) {
      perKategori[p.kategori] = (perKategori[p.kategori] ?? 0) + p.beratDiterima;
    }

    return {
      'totalSetoran': milik.length,
      'jumlahDiterima': diterima.length,
      'jumlahMenunggu': menunggu.length,
      'totalKgDiterima': totalKgDiterima,
      'totalPendapatan': totalPendapatan,
      'danaSudahCair': danaSudahCair,
      'danaMenungguCair': danaMenungguCair,
      'perKategori': perKategori,
    };
  }

  double kualitasLolosSortirPetani(String namaPetani, {String? uid}) {
    final diterima = cariPasokan(
      hanyaPetani: namaPetani,
      hanyaPetaniUid: uid ?? akunAktif?.id,
    ).where((p) => p.status == 'Diterima').toList();
    if (diterima.isEmpty) return 100.0;
    final totalDiajukan = diterima.fold(0.0, (s, p) => s + p.jumlah);
    final totalDiterima = diterima.fold(0.0, (s, p) => s + p.beratDiterima);
    if (totalDiajukan <= 0) return 100.0;
    return ((totalDiterima / totalDiajukan) * 100).clamp(0.0, 100.0);
  }

  double estimasiPendingPetani(String namaPetani, {String? uid}) {
    return cariPasokan(
      hanyaPetani: namaPetani,
      hanyaPetaniUid: uid ?? akunAktif?.id,
    )
        .where((p) => p.status == 'Menunggu')
        .fold(0.0, (s, p) => s + (p.jumlah * (hargaBeli[p.kategori] ?? 0)));
  }

  Map<String, dynamic> analitikRestoran(String namaRestoran, {String? uid}) {
    final milik = cariPesanan(
      hanyaRestoran: namaRestoran,
      hanyaRestoranUid: uid ?? akunAktif?.id,
    );
    final aktif = milik.where((o) => o.statusKirim != 'Selesai').toList();
    final selesai = milik.where((o) => o.statusKirim == 'Selesai').toList();
    final tempo = milik.where((o) => !o.isLunas).toList();

    final double totalBelanja =
        milik.fold(0, (acc, o) => acc + o.totalHarga);
    final double totalKg = milik.fold(0, (acc, o) => acc + o.beratKg);
    final double totalTempo =
        tempo.fold(0, (acc, o) => acc + o.totalHarga);

    final Map<String, double> perKategori = {
      for (final k in daftarKategori) k: 0,
    };
    for (final o in milik) {
      perKategori[o.kategori] = (perKategori[o.kategori] ?? 0) + o.beratKg;
    }

    return {
      'totalOrder': milik.length,
      'jumlahAktif': aktif.length,
      'jumlahSelesai': selesai.length,
      'totalBelanja': totalBelanja,
      'totalKg': totalKg,
      'totalTempo': totalTempo,
      'perKategori': perKategori,
    };
  }

  PesananRestoran? pesananAktifTerbaruResto(
    String namaRestoran, {
    String? uid,
  }) {
    for (final o in cariPesanan(
      hanyaRestoran: namaRestoran,
      hanyaRestoranUid: uid ?? akunAktif?.id,
    )) {
      if (o.statusKirim != 'Selesai') return o;
    }
    return null;
  }

  PesananRestoran? pesananTerakhirResto(String namaRestoran, {String? uid}) {
    final daftar = cariPesanan(
      hanyaRestoran: namaRestoran,
      hanyaRestoranUid: uid ?? akunAktif?.id,
    );
    return daftar.isEmpty ? null : daftar.first;
  }

  // =====================================================
  // 6. FORMATTER & NOTA WHATSAPP
  // =====================================================
  String buatNotaPasokan(Pasokan p) {
    final infoCatatan = (p.catatan != null && p.catatan!.trim().isNotEmpty)
        ? p.catatan!
        : 'Tidak ada catatan';
    final beratTampil = p.status == 'Diterima' ? p.beratDiterima : p.jumlah;
    final infoWadah =
        p.siapkanWadah ? (p.jenisWadah ?? 'Disiapkan') : 'Dibawa kurir gudang';
    final jarak = jarakDariGudang(p.latitude, p.longitude).toStringAsFixed(1);
    final statusDana = p.status != 'Diterima'
        ? '-'
        : (p.danaDicairkan ? 'SUDAH DICAIRKAN' : 'MENUNGGU PENCAIRAN');

    return '''
=== NOTA SETORAN SAUNG LOBSTER ===
ID Setoran   : #PSK-${p.id}
Tanggal      : ${p.tanggal}
Mitra Panen  : ${p.namaPetani}
Lokasi       : ${p.lokasiPetani} (~$jarak km)
----------------------------------
Ukuran       : ${p.kategori}
Kondisi      : ${p.kondisi}
Wadah Panen  : $infoWadah
Berat        : ${beratTampil.toStringAsFixed(1)} kg
Harga / kg   : ${formatRupiah(p.hargaBeliSaatTerima)}
Total Bayar  : ${formatRupiah(p.totalBayar)}
----------------------------------
Pencairan    : ${p.metodePencairan}
Tujuan Dana  : ${p.rekeningTujuan ?? '-'}
Status Dana  : $statusDana
Catatan      : $infoCatatan
''';
  }

  String buatNotaPesanan(PesananRestoran o) {
    final infoCatatan = (o.catatan != null && o.catatan!.trim().isNotEmpty)
        ? o.catatan!
        : 'Tidak ada catatan';
    final statusBayar = o.isLunas ? 'LUNAS' : 'BELUM LUNAS / TEMPO';
    final infoKemasan = o.biayaKemasan <= 0
        ? '${o.jenisKemasan} (GRATIS)'
        : '${o.jenisKemasan} (${formatRupiah(o.biayaKemasan)})';
    final infoGaransi = o.garansiHidup
        ? 'Garansi 100% Lobster Hidup sampai tujuan'
        : 'Standar Segar Dingin';

    return '''
=== INVOICE SAUNG LOBSTER ===
No. Order    : #ORD-${o.id}
Tanggal      : ${o.tanggal}
Pelanggan    : ${o.namaRestoran}
Alamat       : ${o.alamat}
-----------------------------
Produk       : ${o.kategori} (${o.kondisiOrder})
Berat        : ${o.beratKg.toStringAsFixed(1)} kg
Harga / kg   : ${formatRupiah(o.hargaJualPerKg)}
Subtotal     : ${formatRupiah(o.subtotalProduk)}
Kemasan      : $infoKemasan
Jaminan      : $infoGaransi
Total Tagihan: ${formatRupiah(o.totalHarga)}
-----------------------------
Pembayaran   : ${o.metodePembayaran} ($statusBayar)
Status Kirim : ${o.statusKirim.toUpperCase()}
Catatan      : $infoCatatan
''';
  }

  static String formatRupiah(double angka) {
    final negatif = angka < 0;
    final nilai = angka.abs().toStringAsFixed(0);
    final hasil = nilai.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
    return '${negatif ? '-' : ''}Rp$hasil';
  }
}
