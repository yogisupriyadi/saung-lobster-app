import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:saunglobster/models/akun_pengguna.dart';
import 'package:saunglobster/services/firebase_service.dart';
import 'package:saunglobster/services/media_location_service.dart';
import 'package:saunglobster/state/data_saung_lobster.dart';
import 'package:saunglobster/widgets/komponen_ui.dart';

class ProfilPenggunaPage extends StatefulWidget {
  final bool tampilAppBar;

  const ProfilPenggunaPage({super.key, this.tampilAppBar = false});

  @override
  State<ProfilPenggunaPage> createState() => _ProfilPenggunaPageState();
}

class _ProfilPenggunaPageState extends State<ProfilPenggunaPage> {
  bool _sedangKirimReset = false;

  @override
  void initState() {
    super.initState();
    // Pastikan konfigurasi jarak gudang terbaru dimuat dari Firestore
    MediaLocationService.instance.muatKonfigurasiGudang().then((_) {
      if (mounted) setState(() {});
    });
  }

  /// Helper membangun sheet Liquid Glass seragam untuk seluruh modal di Profil
  Future<T?> _tampilkanGlassSheet<T>({
    required BuildContext context,
    required WidgetBuilder builder,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final dark = isTemaGelap(sheetContext);
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              decoration: BoxDecoration(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(30)),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: dark
                      ? [
                          const Color(0xFF241015).withValues(alpha: 0.95),
                          const Color(0xFF11070A).withValues(alpha: 0.97),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.96),
                          const Color(0xFFFFF3F5).withValues(alpha: 0.96),
                        ],
                ),
                border: Border(
                  top: BorderSide(
                    color: dark
                        ? Colors.white.withValues(alpha: 0.20)
                        : merah.withValues(alpha: 0.22),
                    width: 1.2,
                  ),
                ),
              ),
              child: builder(sheetContext),
            ),
          ),
        );
      },
    );
  }

  /// 1. MODAL KHUSUS: Ubah Foto Profil (Kamera / Galeri Base64) & 5 Warna Avatar
  Future<void> _bukaModalAvatar(BuildContext context, AkunPengguna akun) async {
    String? fotoTemp = akun.photoUrl;
    int warnaTemp = akun.avatarColorIndex;
    bool sedangSimpan = false;
    bool sedangAmbilFoto = false;

    final hasil = await _tampilkanGlassSheet<({bool sukses, String judul, String pesan})>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (innerContext, setSheetState) {
            final teksUtama = warnaTeksUtama(innerContext);
            final teksSekunder = warnaTeksSekunder(innerContext);
            final previewAkun = AkunPengguna(
              id: akun.id,
              nama: akun.nama,
              username: akun.username,
              email: akun.email,
              peran: akun.peran,
              noHp: akun.noHp,
              alamat: akun.alamat,
              photoUrl: fotoTemp,
              avatarColorIndex: warnaTemp,
              titikLokasi: akun.titikLokasi,
              kota: akun.kota,
              latitude: akun.latitude,
              longitude: akun.longitude,
            );

            Future<void> ambilFoto(bool dariKamera) async {
              if (sedangAmbilFoto || sedangSimpan) return;
              setSheetState(() => sedangAmbilFoto = true);
              try {
                final dataUri = await MediaLocationService.instance
                    .ambilDanKompresFoto(dariKamera: dariKamera);
                if (!innerContext.mounted) return;
                if (dataUri != null) {
                  setSheetState(() => fotoTemp = dataUri);
                }
              } on MediaLocationException catch (e) {
                if (innerContext.mounted) {
                  await GlassFeedbackDialog.show(
                    innerContext,
                    isSuccess: false,
                    title: e.title,
                    message: e.message,
                  );
                }
              } finally {
                if (innerContext.mounted) {
                  setSheetState(() => sedangAmbilFoto = false);
                }
              }
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.of(innerContext).padding.bottom + 24,
              ),
              child: SingleChildScrollView(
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
                      'Ubah Foto & Warna Avatar',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: teksUtama,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pilih foto dari kamera/galeri atau sesuaikan warna avatar Anda',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: teksSekunder, fontSize: 12),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          GlassAvatar(akun: previewAkun, radius: 48),
                          if (sedangAmbilFoto)
                            Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black.withValues(alpha: 0.45),
                              ),
                              child: const Center(
                                child: SizedBox(
                                  width: 26,
                                  height: 26,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: GlassCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            borderRadius: 18,
                            onTap: () => ambilFoto(true),
                            child: Column(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: merah.withValues(alpha: 0.16),
                                    border: Border.all(
                                      color: merah.withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.photo_camera_rounded,
                                    color: merah,
                                    size: 21,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Kamera',
                                  style: TextStyle(
                                    color: teksUtama,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GlassCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            borderRadius: 18,
                            onTap: () => ambilFoto(false),
                            child: Column(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: hijau.withValues(alpha: 0.16),
                                    border: Border.all(
                                      color: hijau.withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.photo_library_rounded,
                                    color: hijau,
                                    size: 21,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Galeri',
                                  style: TextStyle(
                                    color: teksUtama,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (fotoTemp != null && fotoTemp!.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: sedangSimpan
                            ? null
                            : () => setSheetState(() => fotoTemp = null),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: merah,
                          size: 18,
                        ),
                        label: const Text(
                          'Hapus Foto Profil',
                          style: TextStyle(
                            color: merah,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      'Preset Warna Avatar',
                      style: TextStyle(
                        color: teksSekunder,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(presetWarnaAvatar.length, (i) {
                        final terpilih = warnaTemp == i;
                        return GestureDetector(
                          onTap: sedangSimpan
                              ? null
                              : () => setSheetState(() => warnaTemp = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: presetWarnaAvatar[i],
                              ),
                              border: Border.all(
                                color: terpilih ? Colors.white : Colors.white24,
                                width: terpilih ? 3 : 1.2,
                              ),
                              boxShadow: terpilih
                                  ? [
                                      BoxShadow(
                                        color: presetWarnaAvatar[i]
                                            .first
                                            .withValues(alpha: 0.45),
                                        blurRadius: 12,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: terpilih
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  )
                                : null,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 22),
                    GlassPrimaryButton(
                      label: 'Simpan Tampilan Avatar',
                      icon: Icons.check_circle_outline_rounded,
                      isLoading: sedangSimpan,
                      onPressed: (sedangSimpan || sedangAmbilFoto)
                          ? null
                          : () async {
                              setSheetState(() => sedangSimpan = true);
                              try {
                                final data = DataSaungLobster.instance;
                                final err = data.perbaruiProfilAktif(
                                  nama: akun.nama,
                                  username: akun.username,
                                  noHp: akun.noHp,
                                  alamat: akun.alamat,
                                  titikLokasi: akun.titikLokasi,
                                  kota: akun.kota,
                                  latitude: akun.latitude,
                                  longitude: akun.longitude,
                                  avatarColorIndex: warnaTemp,
                                  photoUrl: fotoTemp ?? '',
                                );
                                if (err != null) {
                                  if (!sheetContext.mounted) return;
                                  Navigator.pop(
                                    sheetContext,
                                    (
                                      sukses: false,
                                      judul: 'Gagal Menyimpan',
                                      pesan: err,
                                    ),
                                  );
                                  return;
                                }
                                await SaungFirebaseService.instance
                                    .saveUserProfile(data.akunAktif!);
                                if (!sheetContext.mounted) return;
                                Navigator.pop(
                                  sheetContext,
                                  (
                                    sukses: true,
                                    judul: 'Avatar Diperbarui',
                                    pesan:
                                        'Foto & warna avatar Anda berhasil disimpan ke profil.',
                                  ),
                                );
                              } catch (e) {
                                if (!sheetContext.mounted) return;
                                Navigator.pop(
                                  sheetContext,
                                  (
                                    sukses: false,
                                    judul: 'Gagal Menyimpan Avatar',
                                    pesan:
                                        'Terjadi kendala saat menyimpan ke Firestore. ($e)',
                                  ),
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (hasil != null && context.mounted) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: hasil.sukses,
        title: hasil.judul,
        message: hasil.pesan,
      );
    }
  }

  /// 2. MODAL RINGKAS: Data Diri & Kontak (Hanya 3 Field)
  Future<void> _bukaModalDataDiri(
    BuildContext context,
    AkunPengguna akun,
  ) async {
    final namaCtrl = TextEditingController(text: akun.nama);
    final userCtrl = TextEditingController(text: akun.username);
    final hpCtrl = TextEditingController(text: akun.noHp);
    bool sedangSimpan = false;

    final hasil = await _tampilkanGlassSheet<({bool sukses, String judul, String pesan})>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (innerContext, setSheetState) {
            final teksUtama = warnaTeksUtama(innerContext);
            final teksSekunder = warnaTeksSekunder(innerContext);

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.of(innerContext).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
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
                      'Data Diri & Kontak',
                      style: TextStyle(
                        color: teksUtama,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Perbarui identitas tampilan dan nomor WhatsApp aktif Anda',
                      style: TextStyle(color: teksSekunder, fontSize: 12),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: namaCtrl,
                      enabled: !sedangSimpan,
                      style: TextStyle(color: teksUtama),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'Nama Lengkap / Usaha',
                        icon: Icons.badge_outlined,
                      ),
                    ),
                    const SizedBox(height: 13),
                    TextField(
                      controller: userCtrl,
                      enabled: !sedangSimpan,
                      style: TextStyle(color: teksUtama),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'Username (tanpa spasi)',
                        icon: Icons.alternate_email_rounded,
                      ),
                    ),
                    const SizedBox(height: 13),
                    TextField(
                      controller: hpCtrl,
                      enabled: !sedangSimpan,
                      keyboardType: TextInputType.phone,
                      style: TextStyle(color: teksUtama),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'No. WhatsApp',
                        icon: Icons.phone_outlined,
                      ),
                    ),
                    const SizedBox(height: 22),
                    GlassPrimaryButton(
                      label: 'Simpan Data Diri',
                      icon: Icons.check_rounded,
                      isLoading: sedangSimpan,
                      onPressed: sedangSimpan
                          ? null
                          : () async {
                              setSheetState(() => sedangSimpan = true);
                              final data = DataSaungLobster.instance;
                              final err = data.perbaruiProfilAktif(
                                nama: namaCtrl.text,
                                username: userCtrl.text,
                                noHp: hpCtrl.text,
                                alamat: akun.alamat,
                                titikLokasi: akun.titikLokasi,
                                kota: akun.kota,
                                latitude: akun.latitude,
                                longitude: akun.longitude,
                                avatarColorIndex: akun.avatarColorIndex,
                                photoUrl: akun.photoUrl,
                              );
                              if (err != null) {
                                setSheetState(() => sedangSimpan = false);
                                if (innerContext.mounted) {
                                  await GlassFeedbackDialog.show(
                                    innerContext,
                                    isSuccess: false,
                                    title: 'Validasi Gagal',
                                    message: err,
                                  );
                                }
                                return;
                              }
                              try {
                                await SaungFirebaseService.instance
                                    .saveUserProfile(data.akunAktif!);
                                if (!sheetContext.mounted) return;
                                Navigator.pop(
                                  sheetContext,
                                  (
                                    sukses: true,
                                    judul: 'Profil Diperbarui',
                                    pesan:
                                        'Data diri dan kontak WhatsApp Anda berhasil diperbarui.',
                                  ),
                                );
                              } catch (e) {
                                if (!sheetContext.mounted) return;
                                Navigator.pop(
                                  sheetContext,
                                  (
                                    sukses: false,
                                    judul: 'Gagal Menyimpan',
                                    pesan:
                                        'Tidak dapat menyinkronkan data ke server. ($e)',
                                  ),
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    namaCtrl.dispose();
    userCtrl.dispose();
    hpCtrl.dispose();

    if (hasil != null && context.mounted) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: hasil.sukses,
        title: hasil.judul,
        message: hasil.pesan,
      );
    }
  }

  /// 3. MODAL KHUSUS: Lokasi & Jangkauan GPS Real-Time (Radius 50 km)
  Future<void> _bukaModalLokasiGps(
    BuildContext context,
    AkunPengguna akun,
  ) async {
    final alamatCtrl = TextEditingController(text: akun.alamat);
    final kotaCtrl = TextEditingController(text: akun.kota);
    final titikCtrl = TextEditingController(text: akun.titikLokasi);
    double latTemp = akun.latitude;
    double lngTemp = akun.longitude;
    bool sedangDeteksiGps = false;
    bool sedangSimpan = false;

    final hasil = await _tampilkanGlassSheet<({bool sukses, String judul, String pesan})>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (innerContext, setSheetState) {
            final teksUtama = warnaTeksUtama(innerContext);
            final teksSekunder = warnaTeksSekunder(innerContext);
            final config = MediaLocationService.instance.cachedConfig;
            final jarakKm = MediaLocationService.instance
                .hitungJarakKeGudangSync(latTemp, lngTemp);
            final dalamJangkauan = jarakKm <= config.maxRadiusKm;

            Future<void> deteksiGpsOtomatis() async {
              if (sedangDeteksiGps || sedangSimpan) return;
              setSheetState(() => sedangDeteksiGps = true);
              try {
                final gps =
                    await MediaLocationService.instance.ambilLokasiGpsSaatIni();
                if (!innerContext.mounted) return;
                setSheetState(() {
                  latTemp = gps.latitude;
                  lngTemp = gps.longitude;
                  alamatCtrl.text = gps.alamatLengkap;
                  kotaCtrl.text = gps.namaKota;
                  titikCtrl.text = gps.titikLokasi;
                });
                await GlassFeedbackDialog.show(
                  innerContext,
                  isSuccess: gps.dalamJangkauan,
                  title: gps.dalamJangkauan
                      ? 'Lokasi GPS Terdeteksi'
                      : 'Lokasi Di Luar Radius',
                  message: gps.dalamJangkauan
                      ? '${gps.namaKota} • Jarak ${gps.jarakKm.toStringAsFixed(1)} km dari Gudang Utama (Dalam jangkauan ${gps.maxRadiusKm.toStringAsFixed(0)} km).'
                      : '${gps.namaKota} • Jarak ${gps.jarakKm.toStringAsFixed(1)} km melebihi batas layanan ${gps.maxRadiusKm.toStringAsFixed(0)} km dari Gudang Utama.',
                );
              } on MediaLocationException catch (e) {
                if (innerContext.mounted) {
                  await GlassFeedbackDialog.show(
                    innerContext,
                    isSuccess: false,
                    title: e.title,
                    message: e.message,
                  );
                }
              } finally {
                if (innerContext.mounted) {
                  setSheetState(() => sedangDeteksiGps = false);
                }
              }
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.of(innerContext).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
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
                      'Lokasi & Jangkauan GPS',
                      style: TextStyle(
                        color: teksUtama,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Gudang Utama: ${config.gudangKota} (Radius maksimal ${config.maxRadiusKm.toStringAsFixed(0)} km)',
                      style: TextStyle(color: teksSekunder, fontSize: 12),
                    ),
                    const SizedBox(height: 16),

                    // TOMBOL BESAR DETEKSI GPS SAAT INI
                    GlassPrimaryButton(
                      label: 'Deteksi Lokasi GPS Saat Ini',
                      icon: Icons.my_location_rounded,
                      warna: hijau,
                      isLoading: sedangDeteksiGps,
                      onPressed:
                          sedangDeteksiGps || sedangSimpan
                              ? null
                              : deteksiGpsOtomatis,
                    ),
                    const SizedBox(height: 14),

                    // KARTU STATUS RADIUS LIVE
                    GlassCard(
                      padding: const EdgeInsets.all(14),
                      borderRadius: 18,
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: (dalamJangkauan ? hijau : merah)
                                  .withValues(alpha: 0.16),
                              border: Border.all(
                                color: (dalamJangkauan ? hijau : merah)
                                    .withValues(alpha: 0.48),
                              ),
                            ),
                            child: Icon(
                              dalamJangkauan
                                  ? Icons.verified_rounded
                                  : Icons.warning_amber_rounded,
                              color: dalamJangkauan ? hijau : merah,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '${jarakKm.toStringAsFixed(1)} km',
                                      style: TextStyle(
                                        color: teksUtama,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    badgeStatus(
                                      innerContext,
                                      dalamJangkauan
                                          ? 'Dalam Jangkauan'
                                          : 'Di Luar Radius',
                                      dalamJangkauan ? hijau : merah,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Koordinat: ${latTemp.toStringAsFixed(4)}, ${lngTemp.toStringAsFixed(4)}',
                                  style: TextStyle(
                                    color: teksSekunder,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    Text(
                      'Preset Cepat Kota Baru Parahyangan',
                      style: TextStyle(
                        color: teksSekunder,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: DataSaungLobster.presetLokasiKBP.map((loc) {
                        return ActionChip(
                          label: Text(loc.$1.split(',').first),
                          avatar: const Icon(Icons.pin_drop_outlined, size: 14),
                          onPressed: () {
                            setSheetState(() {
                              titikCtrl.text = loc.$1;
                              alamatCtrl.text = '${loc.$1}, Bandung Barat';
                              kotaCtrl.text = 'Bandung Barat';
                              latTemp = loc.$2;
                              lngTemp = loc.$3;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: alamatCtrl,
                      enabled: !sedangSimpan,
                      maxLines: 2,
                      style: TextStyle(color: teksUtama),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'Alamat Lengkap',
                        icon: Icons.home_outlined,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: kotaCtrl,
                      enabled: !sedangSimpan,
                      style: TextStyle(color: teksUtama),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'Kota / Kabupaten',
                        icon: Icons.location_city_outlined,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titikCtrl,
                      enabled: !sedangSimpan,
                      style: TextStyle(color: teksUtama),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'Patokan / Nama Lokasi',
                        icon: Icons.location_on_outlined,
                      ),
                    ),
                    const SizedBox(height: 20),
                    GlassPrimaryButton(
                      label: 'Simpan Lokasi',
                      icon: Icons.save_rounded,
                      isLoading: sedangSimpan,
                      onPressed: sedangSimpan || sedangDeteksiGps
                          ? null
                          : () async {
                              if (alamatCtrl.text.trim().isEmpty) {
                                await GlassFeedbackDialog.show(
                                  innerContext,
                                  isSuccess: false,
                                  title: 'Alamat Kosong',
                                  message: 'Mohon isi alamat lengkap Anda.',
                                );
                                return;
                              }
                              setSheetState(() => sedangSimpan = true);
                              final data = DataSaungLobster.instance;
                              final err = data.perbaruiProfilAktif(
                                nama: akun.nama,
                                username: akun.username,
                                noHp: akun.noHp,
                                alamat: alamatCtrl.text,
                                titikLokasi: titikCtrl.text.trim().isEmpty
                                    ? alamatCtrl.text.trim()
                                    : titikCtrl.text.trim(),
                                kota: kotaCtrl.text.trim().isEmpty
                                    ? 'Bandung Barat'
                                    : kotaCtrl.text.trim(),
                                latitude: latTemp,
                                longitude: lngTemp,
                                avatarColorIndex: akun.avatarColorIndex,
                                photoUrl: akun.photoUrl,
                              );
                              if (err != null) {
                                setSheetState(() => sedangSimpan = false);
                                if (innerContext.mounted) {
                                  await GlassFeedbackDialog.show(
                                    innerContext,
                                    isSuccess: false,
                                    title: 'Gagal Menyimpan',
                                    message: err,
                                  );
                                }
                                return;
                              }
                              try {
                                await SaungFirebaseService.instance
                                    .saveUserProfile(data.akunAktif!);
                                if (!sheetContext.mounted) return;
                                Navigator.pop(
                                  sheetContext,
                                  (
                                    sukses: true,
                                    judul: 'Lokasi Tersimpan',
                                    pesan:
                                        'Alamat & titik GPS (${jarakKm.toStringAsFixed(1)} km dari gudang) berhasil disimpan.',
                                  ),
                                );
                              } catch (e) {
                                if (!sheetContext.mounted) return;
                                Navigator.pop(
                                  sheetContext,
                                  (
                                    sukses: false,
                                    judul: 'Gagal Menyimpan Lokasi',
                                    pesan:
                                        'Terjadi kendala saat menyimpan ke Firestore. ($e)',
                                  ),
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    alamatCtrl.dispose();
    kotaCtrl.dispose();
    titikCtrl.dispose();

    if (hasil != null && context.mounted) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: hasil.sukses,
        title: hasil.judul,
        message: hasil.pesan,
      );
    }
  }

  /// 4. KIRIM LINK GANTI PASSWORD KE EMAIL VIA FIREBASE AUTH
  Future<void> _kirimLinkResetPassword(
    BuildContext context,
    AkunPengguna akun,
  ) async {
    if (_sedangKirimReset) return;
    setState(() => _sedangKirimReset = true);
    try {
      final res =
          await SaungFirebaseService.instance.sendPasswordResetEmail(akun.email);
      if (!context.mounted) return;
      await GlassFeedbackDialog.show(
        context,
        isSuccess: res.isSuccess,
        title: res.title,
        message: res.message,
      );
    } finally {
      if (mounted) setState(() => _sedangKirimReset = false);
    }
  }

  Color _warnaPeran(String peran) {
    if (peran == 'Petani') return hijau;
    if (peran == 'Restoran') return emas;
    return merah;
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top + kToolbarHeight + 8;

    final isi = AnimatedBuilder(
      animation: DataSaungLobster.instance,
      builder: (context, _) {
        final data = DataSaungLobster.instance;
        final akun = data.akunAktif;
        final teksUtama = warnaTeksUtama(context);
        final teksSekunder = warnaTeksSekunder(context);

        if (akun == null) {
          return const GlassSkeletonList(itemCount: 3);
        }

        final config = MediaLocationService.instance.cachedConfig;
        final jarakKm = MediaLocationService.instance
            .hitungJarakKeGudangSync(akun.latitude, akun.longitude);
        final dalamJangkauan = jarakKm <= config.maxRadiusKm;
        final warnaRole = _warnaPeran(akun.peran);

        return ListView(
          padding: EdgeInsets.fromLTRB(
            18,
            widget.tampilAppBar ? topPad : 12,
            18,
            widget.tampilAppBar ? 32 : 124,
          ),
          children: [
            // =====================================================
            // 1. HEADER PROFIL RINGKAS (AVATAR + TOMBOL KAMERA)
            // =====================================================
            GlassCard(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
              borderRadius: 26,
              child: Column(
                children: [
                  GestureDetector(
                    onTap: () => _bukaModalAvatar(context, akun),
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        GlassAvatar(akun: akun, radius: 48),
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [merah, merahTua],
                            ),
                            border: Border.all(
                              color: Colors.white,
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: merah.withValues(alpha: 0.45),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    akun.nama,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: teksUtama,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Text(
                        '@${akun.username}',
                        style: TextStyle(
                          color: teksSekunder,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      badgeStatus(context, akun.peran, warnaRole),
                      if (akun.isVerified) badgeTerverifikasi(context),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    akun.email,
                    style: TextStyle(
                      color: teksSekunder.withValues(alpha: 0.85),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // =====================================================
            // 2. GRUP MENU TERPISAH: AKUN & LOKASI
            // =====================================================
            judulBagian(context, 'Pengaturan Profil'),

            // Menu 1: Data Diri & Kontak
            GlassCard(
              padding: const EdgeInsets.all(16),
              borderRadius: 20,
              onTap: () => _bukaModalDataDiri(context, akun),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: merah.withValues(alpha: 0.16),
                      border: Border.all(color: merah.withValues(alpha: 0.42)),
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: merah,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Data Diri & Kontak',
                          style: TextStyle(
                            color: teksUtama,
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${akun.nama} • WA ${akun.noHp}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: teksSekunder, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: teksSekunder),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Menu 2: Lokasi & Jangkauan GPS
            GlassCard(
              padding: const EdgeInsets.all(16),
              borderRadius: 20,
              onTap: () => _bukaModalLokasiGps(context, akun),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: (dalamJangkauan ? hijau : merah)
                              .withValues(alpha: 0.16),
                          border: Border.all(
                            color: (dalamJangkauan ? hijau : merah)
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        child: Icon(
                          Icons.my_location_rounded,
                          color: dalamJangkauan ? hijau : merah,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Lokasi & Jangkauan GPS',
                              style: TextStyle(
                                color: teksUtama,
                                fontWeight: FontWeight.bold,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${akun.kota} • ${jarakKm.toStringAsFixed(1)} km dari Gudang',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: teksSekunder,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: teksSekunder),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: isTemaGelap(context)
                          ? Colors.white.withValues(alpha: 0.05)
                          : merah.withValues(alpha: 0.04),
                      border: Border.all(
                        color: isTemaGelap(context)
                            ? Colors.white.withValues(alpha: 0.10)
                            : merah.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          akun.alamat,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: teksUtama,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            badgeStatus(
                              context,
                              dalamJangkauan
                                  ? 'Dalam Jangkauan'
                                  : 'Di Luar Radius',
                              dalamJangkauan ? hijau : merah,
                            ),
                            Text(
                              'Maks ${config.maxRadiusKm.toStringAsFixed(0)} km',
                              style: TextStyle(
                                color: teksSekunder,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // =====================================================
            // 3. TAMPILAN APLIKASI & 4. KEAMANAN AKUN
            // =====================================================
            judulBagian(context, 'Tampilan & Keamanan'),

            // Menu 3: Tampilan Aplikasi
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              borderRadius: 20,
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: (data.isDarkMode ? merah : emas)
                          .withValues(alpha: 0.16),
                      border: Border.all(
                        color: (data.isDarkMode ? merah : emas)
                            .withValues(alpha: 0.42),
                      ),
                    ),
                    child: Icon(
                      data.isDarkMode
                          ? Icons.dark_mode_rounded
                          : Icons.light_mode_rounded,
                      color: data.isDarkMode ? merah : emas,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tampilan Aplikasi',
                          style: TextStyle(
                            color: teksUtama,
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          data.isDarkMode
                              ? 'Mode Gelap Aktif'
                              : 'Mode Terang Aktif',
                          style: TextStyle(color: teksSekunder, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const ThemeToggleButton(size: 38),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Menu 4: Keamanan Akun (Kirim Link Ganti Password ke Email)
            GlassCard(
              padding: const EdgeInsets.all(16),
              borderRadius: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: emas.withValues(alpha: 0.16),
                          border: Border.all(
                            color: emas.withValues(alpha: 0.45),
                          ),
                        ),
                        child: const Icon(
                          Icons.lock_reset_rounded,
                          color: emas,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Keamanan Akun',
                              style: TextStyle(
                                color: teksUtama,
                                fontWeight: FontWeight.bold,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Tautan ganti password dikirim ke ${akun.email}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: teksSekunder,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GlassPrimaryButton(
                    label: 'Kirim Link Ganti Password ke Email',
                    icon: Icons.mark_email_read_outlined,
                    warna: emas,
                    isLoading: _sedangKirimReset,
                    onPressed: _sedangKirimReset
                        ? null
                        : () => _kirimLinkResetPassword(context, akun),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            GlassPrimaryButton(
              label: 'Keluar dari Akun',
              icon: Icons.logout_rounded,
              warna: merahTua,
              onPressed: () async {
                await SaungFirebaseService.instance.signOut();
                if (context.mounted) {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                }
              },
            ),
          ],
        );
      },
    );

    if (!widget.tampilAppBar) return isi;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Profil & Lokasi')),
      body: LiquidBackground(
        child: Stack(
          children: [
            isi,
            TopHeaderFade(
              height: MediaQuery.of(context).padding.top + kToolbarHeight,
            ),
          ],
        ),
      ),
    );
  }
}
