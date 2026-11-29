import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:saunglobster/widgets/komponen_ui.dart';

/// Konfigurasi gudang & batas radius jangkauan dari Firestore `settings/app_config`.
class AppLocationConfig {
  final double maxRadiusKm;
  final String gudangAlamat;
  final String gudangKota;
  final double gudangLat;
  final double gudangLng;

  const AppLocationConfig({
    this.maxRadiusKm = 50.0,
    this.gudangAlamat =
        'Jl. Parahyangan Raya Kav. 12, Kota Baru Parahyangan, Padalarang',
    this.gudangKota = 'Bandung Barat',
    this.gudangLat = -6.8614,
    this.gudangLng = 107.4758,
  });

  factory AppLocationConfig.fromMap(Map<String, dynamic> data) {
    return AppLocationConfig(
      maxRadiusKm: (data['maxRadiusKm'] as num?)?.toDouble() ?? 50.0,
      gudangAlamat: (data['gudangAlamat'] as String?) ??
          'Jl. Parahyangan Raya Kav. 12, Kota Baru Parahyangan, Padalarang',
      gudangKota: (data['gudangKota'] as String?) ?? 'Bandung Barat',
      gudangLat: (data['gudangLat'] as num?)?.toDouble() ?? -6.8614,
      gudangLng: (data['gudangLng'] as num?)?.toDouble() ?? 107.4758,
    );
  }
}

/// Hasil pemilihan foto dari modal Kamera/Galeri.
class FotoPickerResult {
  final String? dataUri;
  final bool hapusFoto;
  final String? errorMessage;

  const FotoPickerResult({
    this.dataUri,
    this.hapusFoto = false,
    this.errorMessage,
  });
}

/// Hasil deteksi GPS real-time + geocoding + perhitungan jarak ke gudang.
class HasilLokasiGps {
  final double latitude;
  final double longitude;
  final String alamatLengkap;
  final String namaKota;
  final String titikLokasi;
  final double jarakKm;
  final double maxRadiusKm;
  final bool dalamJangkauan;

  const HasilLokasiGps({
    required this.latitude,
    required this.longitude,
    required this.alamatLengkap,
    required this.namaKota,
    required this.titikLokasi,
    required this.jarakKm,
    required this.maxRadiusKm,
    required this.dalamJangkauan,
  });
}

class MediaLocationException implements Exception {
  final String title;
  final String message;

  const MediaLocationException({
    required this.title,
    required this.message,
  });

  @override
  String toString() => message;
}

enum _PilihanSumberFoto { kamera, galeri, hapus }

class MediaLocationService {
  MediaLocationService._();

  static final MediaLocationService instance = MediaLocationService._();

  static const int maxFotoBytes = 300 * 1024; // 300 KB batas Spark Free Tier

  final ImagePicker _picker = ImagePicker();
  AppLocationConfig _cachedConfig = const AppLocationConfig();
  bool _configLoaded = false;

  AppLocationConfig get cachedConfig => _cachedConfig;

  void setCachedConfig(AppLocationConfig config) {
    _cachedConfig = config;
    _configLoaded = true;
  }

  /// Mengambil konfigurasi radius & lokasi gudang dari Firestore `settings/app_config`.
  Future<AppLocationConfig> muatKonfigurasiGudang({
    bool forceRefresh = false,
  }) async {
    if (_configLoaded && !forceRefresh) return _cachedConfig;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('settings')
          .doc('app_config')
          .get();
      if (snap.exists && snap.data() != null) {
        _cachedConfig = AppLocationConfig.fromMap(snap.data()!);
      }
      _configLoaded = true;
    } catch (e) {
      debugPrint('muatKonfigurasiGudang fallback default: $e');
    }
    return _cachedConfig;
  }

  /// Menghitung jarak Haversine (km) antara dua titik koordinat.
  double hitungJarakHaversineKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  double _degToRad(double deg) => deg * (math.pi / 180.0);

  /// Menghitung jarak sinkron (menggunakan konfigurasi gudang terbaru/cache).
  double hitungJarakKeGudangSync(double lat, double lng) {
    return hitungJarakHaversineKm(
      _cachedConfig.gudangLat,
      _cachedConfig.gudangLng,
      lat,
      lng,
    );
  }

  /// Memvalidasi apakah koordinat berada dalam batas radius dari Gudang Utama.
  Future<({double jarakKm, double maxRadiusKm, bool dalamJangkauan})>
      validasiRadiusKeGudang(double lat, double lng) async {
    final config = await muatKonfigurasiGudang();
    final jarak = hitungJarakHaversineKm(
      config.gudangLat,
      config.gudangLng,
      lat,
      lng,
    );
    return (
      jarakKm: jarak,
      maxRadiusKm: config.maxRadiusKm,
      dalamJangkauan: jarak <= config.maxRadiusKm,
    );
  }

  /// Mengambil foto dari Kamera/Galeri, mengompres (quality 55, max 640x640),
  /// memvalidasi ukuran <= 300 KB, lalu mengembalikan Data URI Base64.
  Future<String?> ambilDanKompresFoto({required bool dariKamera}) async {
    try {
      final picked = await _picker.pickImage(
        source: dariKamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 55,
        maxWidth: 640,
        maxHeight: 640,
      );

      if (picked == null) return null;

      final bytes = await picked.readAsBytes();
      if (bytes.lengthInBytes > maxFotoBytes) {
        final kb = (bytes.lengthInBytes / 1024).toStringAsFixed(0);
        throw MediaLocationException(
          title: 'Ukuran Foto Terlalu Besar',
          message:
              'Foto berukuran $kb KB melebihi batas maksimal 300 KB. Silakan pilih foto yang lebih ringan atau potret ulang.',
        );
      }

      return 'data:image/jpeg;base64,${base64Encode(bytes)}';
    } on MediaLocationException {
      rethrow;
    } catch (e) {
      throw MediaLocationException(
        title: dariKamera ? 'Kamera Tidak Tersedia' : 'Gagal Membuka Galeri',
        message:
            'Pastikan izin ${dariKamera ? 'kamera' : 'penyimpanan/foto'} sudah diaktifkan di pengaturan perangkat. ($e)',
      );
    }
  }

  /// Menampilkan bottom sheet Liquid Glass untuk memilih Kamera, Galeri, atau Hapus Foto.
  Future<FotoPickerResult?> pilihSumberFoto(
    BuildContext context, {
    bool sudahAdaFoto = false,
    String judul = 'Pilih Sumber Foto',
    String subjudul = 'Foto akan dikompres otomatis agar ringan & cepat dimuat',
  }) async {
    final pilihan = await showModalBottomSheet<_PilihanSumberFoto>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        final dark = isTemaGelap(sheetContext);
        final teksUtama = warnaTeksUtama(sheetContext);
        final teksSekunder = warnaTeksSekunder(sheetContext);

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.of(sheetContext).padding.bottom + 24,
              ),
              decoration: BoxDecoration(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(30)),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: dark
                      ? [
                          const Color(0xFF261116).withValues(alpha: 0.94),
                          const Color(0xFF12080B).withValues(alpha: 0.96),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.95),
                          const Color(0xFFFFF3F5).withValues(alpha: 0.96),
                        ],
                ),
                border: Border(
                  top: BorderSide(
                    color: dark
                        ? Colors.white.withValues(alpha: 0.22)
                        : merah.withValues(alpha: 0.22),
                    width: 1.2,
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: teksSekunder.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    judul,
                    style: TextStyle(
                      color: teksUtama,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subjudul,
                    style: TextStyle(color: teksSekunder, fontSize: 12),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _KartuOpsiFoto(
                          ikon: Icons.photo_camera_rounded,
                          judul: 'Ambil dari Kamera',
                          keterangan: 'Potret langsung',
                          warna: merah,
                          onTap: () => Navigator.pop(
                            sheetContext,
                            _PilihanSumberFoto.kamera,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _KartuOpsiFoto(
                          ikon: Icons.photo_library_rounded,
                          judul: 'Pilih dari Galeri',
                          keterangan: 'Dari penyimpanan',
                          warna: hijau,
                          onTap: () => Navigator.pop(
                            sheetContext,
                            _PilihanSumberFoto.galeri,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (sudahAdaFoto) ...[
                    const SizedBox(height: 12),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      borderRadius: 16,
                      onTap: () => Navigator.pop(
                        sheetContext,
                        _PilihanSumberFoto.hapus,
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            color: merah,
                            size: 19,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Hapus Foto Saat Ini',
                            style: TextStyle(
                              color: merah,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );

    if (pilihan == null) return null;
    if (pilihan == _PilihanSumberFoto.hapus) {
      return const FotoPickerResult(hapusFoto: true);
    }

    try {
      final dataUri = await ambilDanKompresFoto(
        dariKamera: pilihan == _PilihanSumberFoto.kamera,
      );
      if (dataUri == null) return null;
      return FotoPickerResult(dataUri: dataUri);
    } on MediaLocationException catch (e) {
      return FotoPickerResult(errorMessage: e.message);
    }
  }

  /// Mendeteksi lokasi GPS saat ini, reverse geocoding alamat + kota/kabupaten,
  /// serta menghitung jarak Haversine ke Gudang Utama dari `settings/app_config`.
  Future<HasilLokasiGps> ambilLokasiGpsSaatIni() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const MediaLocationException(
        title: 'GPS Tidak Aktif',
        message:
            'Layanan lokasi (GPS) pada perangkat Anda belum aktif. Aktifkan GPS lalu coba lagi.',
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw const MediaLocationException(
          title: 'Izin Lokasi Ditolak',
          message:
              'Aplikasi memerlukan izin lokasi untuk mendeteksi alamat dan menghitung jarak ke Gudang Utama.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw const MediaLocationException(
        title: 'Izin Lokasi Diblokir Permanen',
        message:
            'Izin lokasi ditolak permanen. Buka Pengaturan Aplikasi di perangkat Anda untuk mengaktifkan akses lokasi.',
      );
    }

    Position pos;
    try {
      pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (e) {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        pos = lastKnown;
      } else {
        throw MediaLocationException(
          title: 'Gagal Mendeteksi GPS',
          message:
              'Sinyal GPS tidak ditemukan atau waktu habis. Pastikan Anda berada di area dengan sinyal baik. ($e)',
        );
      }
    }

    String alamatLengkap =
        'Lat ${pos.latitude.toStringAsFixed(5)}, Lng ${pos.longitude.toStringAsFixed(5)}';
    String namaKota = 'Tidak Diketahui';
    String titikLokasi = 'Titik GPS Saat Ini';

    try {
      final geocoding = Geocoding(locale: const Locale('id', 'ID'));
      final placemarks = await geocoding.placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final bagianAlamat = <String>[
          if ((p.street ?? '').trim().isNotEmpty) p.street!.trim(),
          if ((p.subLocality ?? '').trim().isNotEmpty) p.subLocality!.trim(),
          if ((p.locality ?? '').trim().isNotEmpty) p.locality!.trim(),
          if ((p.subAdministrativeArea ?? '').trim().isNotEmpty)
            p.subAdministrativeArea!.trim(),
          if ((p.administrativeArea ?? '').trim().isNotEmpty)
            p.administrativeArea!.trim(),
        ];

        // Hilangkan duplikasi berturut-turut
        final unik = <String>[];
        for (final item in bagianAlamat) {
          if (!unik.any((u) => u.toLowerCase() == item.toLowerCase())) {
            unik.add(item);
          }
        }

        if (unik.isNotEmpty) {
          alamatLengkap = unik.join(', ');
        }

        final kandidatKota = (p.subAdministrativeArea ?? '').trim().isNotEmpty
            ? p.subAdministrativeArea!.trim()
            : (p.locality ?? '').trim().isNotEmpty
                ? p.locality!.trim()
                : (p.administrativeArea ?? '').trim();
        if (kandidatKota.isNotEmpty) {
          namaKota = kandidatKota;
        }

        final patokan = <String>[
          if ((p.street ?? '').trim().isNotEmpty) p.street!.trim(),
          if ((p.subLocality ?? '').trim().isNotEmpty) p.subLocality!.trim(),
        ];
        if (patokan.isNotEmpty) {
          titikLokasi = patokan.join(', ');
        } else if (kandidatKota.isNotEmpty) {
          titikLokasi = kandidatKota;
        }
      }
    } catch (e) {
      debugPrint('Geocoding fallback koordinat: $e');
    }

    final config = await muatKonfigurasiGudang(forceRefresh: true);
    final jarakKm = hitungJarakHaversineKm(
      config.gudangLat,
      config.gudangLng,
      pos.latitude,
      pos.longitude,
    );

    return HasilLokasiGps(
      latitude: pos.latitude,
      longitude: pos.longitude,
      alamatLengkap: alamatLengkap,
      namaKota: namaKota,
      titikLokasi: titikLokasi,
      jarakKm: jarakKm,
      maxRadiusKm: config.maxRadiusKm,
      dalamJangkauan: jarakKm <= config.maxRadiusKm,
    );
  }
}

class _KartuOpsiFoto extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String keterangan;
  final Color warna;
  final VoidCallback onTap;

  const _KartuOpsiFoto({
    required this.ikon,
    required this.judul,
    required this.keterangan,
    required this.warna,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      borderRadius: 20,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: warna.withValues(alpha: 0.16),
              border: Border.all(color: warna.withValues(alpha: 0.45)),
            ),
            child: Icon(ikon, color: warna, size: 25),
          ),
          const SizedBox(height: 11),
          Text(
            judul,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: warnaTeksUtama(context),
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            keterangan,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: warnaTeksSekunder(context),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
