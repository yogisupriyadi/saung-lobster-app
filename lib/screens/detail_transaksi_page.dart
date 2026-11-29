import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:saunglobster/models/pasokan.dart';
import 'package:saunglobster/models/pesanan_restoran.dart';
import 'package:saunglobster/services/media_location_service.dart';
import 'package:saunglobster/state/data_saung_lobster.dart';
import 'package:saunglobster/widgets/komponen_ui.dart';
import 'package:url_launcher/url_launcher.dart';

String _normalisasiNomorWa(String? raw) {
  if (raw == null) return '';
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return '';
  if (digits.startsWith('0')) return '62${digits.substring(1)}';
  if (digits.startsWith('8')) return '62$digits';
  return digits;
}

Future<void> _bukaWhatsApp(
  BuildContext context, {
  String? noHp,
  required String teks,
}) async {
  final nomor62 = _normalisasiNomorWa(noHp);
  final encoded = Uri.encodeComponent(teks);
  final urlStr = nomor62.isNotEmpty
      ? 'https://wa.me/$nomor62?text=$encoded'
      : 'https://wa.me/?text=$encoded';
  final uri = Uri.parse(urlStr);

  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'WhatsApp Tidak Tersedia',
        message:
            'Tidak dapat membuka WhatsApp. Nota dapat disalin manual menggunakan tombol Salin.',
      );
    }
  } catch (e) {
    if (context.mounted) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Gagal Membuka WhatsApp',
        message: 'Pastikan aplikasi WhatsApp atau browser terpasang. ($e)',
      );
    }
  }
}

Future<void> _bukaGoogleMaps(
  BuildContext context, {
  required double lat,
  required double lng,
}) async {
  final uri = Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
  );
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Google Maps Tidak Tersedia',
        message: 'Tidak dapat membuka aplikasi Google Maps di perangkat ini.',
      );
    }
  } catch (e) {
    if (context.mounted) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Gagal Membuka Peta',
        message: 'Terjadi kendala saat membuka rute Google Maps. ($e)',
      );
    }
  }
}

class DetailPasokanPage extends StatelessWidget {
  final Pasokan pasokan;
  final bool tampilJarak;
  final bool isAdmin;

  const DetailPasokanPage({
    super.key,
    required this.pasokan,
    this.tampilJarak = false,
    this.isAdmin = false,
  });

  @override
  Widget build(BuildContext context) {
    final headerH = MediaQuery.of(context).padding.top + kToolbarHeight;

    return AnimatedBuilder(
      animation: DataSaungLobster.instance,
      builder: (context, _) {
        final data = DataSaungLobster.instance;
        final livePasokan = data.pasokan.firstWhere(
          (p) => p.docId == pasokan.docId,
          orElse: () => pasokan,
        );
        final teksUtama = warnaTeksUtama(context);
        final teksSekunder = warnaTeksSekunder(context);
        final warnaStatus = livePasokan.status == 'Diterima'
            ? hijau
            : livePasokan.status == 'Ditolak'
                ? merah
                : emas;
        final jarakKm = data.jarakDariGudang(
          livePasokan.latitude,
          livePasokan.longitude,
        );
        final menit = data.estimasiMenit(jarakKm);
        final infoWadah = livePasokan.siapkanWadah
            ? (livePasokan.jenisWadah ?? 'Disiapkan Mitra')
            : 'Dibawa kurir gudang';

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(title: const Text('Detail Setoran')),
          body: LiquidBackground(
            child: Stack(
              children: [
                ListView(
                  padding: EdgeInsets.fromLTRB(18, headerH + 10, 18, 32),
                  children: [
                    if (livePasokan.fotoProdukUrl != null &&
                        livePasokan.fotoProdukUrl!.isNotEmpty) ...[
                      GlassCard(
                        padding: EdgeInsets.zero,
                        borderRadius: 22,
                        onTap: () => showFullscreenPhotoDialog(
                          context,
                          source: livePasokan.fotoProdukUrl!,
                          title: 'Foto Panen #PSK-${livePasokan.id}',
                        ),
                        child: Stack(
                          children: [
                            AdaptivePhotoView(
                              source: livePasokan.fotoProdukUrl,
                              height: 190,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              borderRadius: BorderRadius.circular(22),
                              errorWidget: Container(
                                height: 120,
                                alignment: Alignment.center,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.broken_image_outlined,
                                      color: teksSekunder,
                                      size: 32,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Foto produk tidak dapat dimuat',
                                      style: TextStyle(
                                        color: teksSekunder,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 10,
                              right: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: Colors.black.withValues(alpha: 0.58),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.zoom_in_rounded,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Perbesar',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    GlassCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '#PSK-${pasokan.id}',
                                style: TextStyle(
                                  color: teksUtama,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Wrap(
                                spacing: 6,
                                children: [
                                  badgeStatus(
                                    context,
                                    livePasokan.status,
                                    warnaStatus,
                                  ),
                                  if (livePasokan.status == 'Diterima')
                                    badgeStatus(
                                      context,
                                      livePasokan.danaDicairkan
                                          ? 'Dana Cair'
                                          : 'Belum Cair',
                                      livePasokan.danaDicairkan ? hijau : emas,
                                    ),
                                ],
                              ),
                            ],
                          ),
                          Divider(
                            height: 26,
                            color: teksSekunder.withValues(alpha: 0.2),
                          ),
                          _barisInfo(context, 'Mitra Panen', pasokan.namaPetani),
                          _barisInfo(context, 'Lokasi', pasokan.lokasiPetani),
                          if (tampilJarak)
                            _barisInfo(
                              context,
                              'Jarak Gudang',
                              '${jarakKm.toStringAsFixed(1)} km (±$menit mnt)',
                              warnaNilai: merah,
                              tebal: true,
                            ),
                          _barisInfo(context, 'Tanggal', pasokan.tanggal),
                          _barisInfo(context, 'Ukuran', pasokan.kategori),
                          _barisInfo(context, 'Kondisi', pasokan.kondisi),
                          _barisInfo(context, 'Wadah Panen', infoWadah),
                          _barisInfo(
                            context,
                            'Estimasi Awal',
                            '${pasokan.jumlah} kg',
                          ),
                          if (pasokan.status == 'Diterima') ...[
                            _barisInfo(
                              context,
                              'Berat Diterima',
                              '${pasokan.beratDiterima} kg',
                            ),
                            _barisInfo(
                              context,
                              'Harga / kg',
                              rupiah(pasokan.hargaBeliSaatTerima),
                            ),
                            Divider(
                              height: 24,
                              color: teksSekunder.withValues(alpha: 0.2),
                            ),
                            _barisInfo(
                              context,
                              'Total Pembayaran',
                              rupiah(pasokan.totalBayar),
                              tebal: true,
                              warnaNilai: hijau,
                            ),
                          ],
                          Divider(
                            height: 24,
                            color: teksSekunder.withValues(alpha: 0.2),
                          ),
                          _barisInfo(
                            context,
                            'Pengambilan Dana',
                            pasokan.metodePencairan,
                          ),
                          _barisInfo(
                            context,
                            'Rekening / Tujuan',
                            pasokan.rekeningTujuan ?? '-',
                          ),
                          _barisInfo(
                            context,
                            'Catatan',
                            pasokan.catatan ?? 'Tidak ada catatan',
                          ),
                        ],
                      ),
                    ),

                    if (isAdmin && livePasokan.status == 'Diterima') ...[
                      const SizedBox(height: 16),
                      GlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Status Pencairan Dana Mitra',
                            style: TextStyle(
                              color: teksUtama,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            livePasokan.danaDicairkan
                                ? 'Dana ${rupiah(livePasokan.totalBayar)} sudah dicairkan via ${livePasokan.metodePencairan}'
                                : 'Tandai aktif setelah dana dikirim ke mitra panen',
                            style: TextStyle(color: teksSekunder, fontSize: 12),
                          ),
                          value: livePasokan.danaDicairkan,
                          activeThumbColor: hijau,
                          onChanged: (val) async {
                            final err = await data.cairkanDanaPetani(
                              livePasokan,
                              val,
                            );
                            if (!context.mounted) return;
                            await GlassFeedbackDialog.show(
                              context,
                              isSuccess: err == null,
                              title: err == null
                                  ? (val
                                      ? 'Dana Dicairkan'
                                      : 'Status Pencairan Dibatalkan')
                                  : 'Gagal Memperbarui',
                              message: err ??
                                  (val
                                      ? 'Dana ${rupiah(livePasokan.totalBayar)} ditandai telah dicairkan.'
                                      : 'Status pencairan dikembalikan ke Menunggu Cair.'),
                            );
                          },
                        ),
                      ),
                    ],

                    // KARTU BUKTI PENCAIRAN DANA (UPLOAD ADMIN / LIHAT & ZOOM PETANI)
                    if (livePasokan.status == 'Diterima' ||
                        (livePasokan.buktiCairUrl != null &&
                            livePasokan.buktiCairUrl!.isNotEmpty)) ...[
                      const SizedBox(height: 16),
                      GlassCard(
                        padding: const EdgeInsets.all(16),
                        borderRadius: 22,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Bukti Pencairan Dana',
                                  style: TextStyle(
                                    color: teksUtama,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.5,
                                  ),
                                ),
                                badgeStatus(
                                  context,
                                  (livePasokan.buktiCairUrl != null &&
                                          livePasokan.buktiCairUrl!.isNotEmpty)
                                      ? 'Tersedia'
                                      : 'Belum Ada',
                                  (livePasokan.buktiCairUrl != null &&
                                          livePasokan.buktiCairUrl!.isNotEmpty)
                                      ? hijau
                                      : emas,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (livePasokan.buktiCairUrl != null &&
                                livePasokan.buktiCairUrl!.isNotEmpty) ...[
                              GestureDetector(
                                onTap: () => showFullscreenPhotoDialog(
                                  context,
                                  source: livePasokan.buktiCairUrl!,
                                  title:
                                      'Bukti Pencairan #PSK-${livePasokan.id}',
                                ),
                                child: Stack(
                                  children: [
                                    AdaptivePhotoView(
                                      source: livePasokan.buktiCairUrl,
                                      height: 165,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    Positioned(
                                      bottom: 8,
                                      right: 8,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          color: Colors.black
                                              .withValues(alpha: 0.60),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.zoom_in_rounded,
                                              color: Colors.white,
                                              size: 13,
                                            ),
                                            SizedBox(width: 4),
                                            Text(
                                              'Zoom',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                            ] else if (!isAdmin) ...[
                              Text(
                                'Bukti transfer pencairan dari Admin akan muncul di sini setelah dana dicairkan.',
                                style: TextStyle(
                                  color: teksSekunder,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                            if (isAdmin)
                              GlassPrimaryButton(
                                label: (livePasokan.buktiCairUrl != null &&
                                        livePasokan.buktiCairUrl!.isNotEmpty)
                                    ? 'Ganti Bukti Transfer Pencairan'
                                    : 'Upload Bukti Transfer Pencairan',
                                icon: Icons.upload_file_rounded,
                                warna: hijau,
                                onPressed: () async {
                                  final hasil = await MediaLocationService
                                      .instance
                                      .pilihSumberFoto(
                                    context,
                                    sudahAdaFoto:
                                        livePasokan.buktiCairUrl != null &&
                                            livePasokan
                                                .buktiCairUrl!.isNotEmpty,
                                    judul: 'Upload Bukti Transfer Pencairan',
                                  );
                                  if (hasil == null || !context.mounted) return;
                                  if (hasil.errorMessage != null) {
                                    await GlassFeedbackDialog.show(
                                      context,
                                      isSuccess: false,
                                      title: 'Gagal Memuat Foto',
                                      message: hasil.errorMessage!,
                                    );
                                    return;
                                  }

                                  bool tandaiCair = false;
                                  if (!hasil.hapusFoto &&
                                      !livePasokan.danaDicairkan) {
                                    tandaiCair = await showDialog<bool>(
                                          context: context,
                                          builder: (dlgCtx) => AlertDialog(
                                            title: Text(
                                              'Tandai Dana Cair?',
                                              style: TextStyle(
                                                color: warnaTeksUtama(dlgCtx),
                                              ),
                                            ),
                                            content: Text(
                                              'Sekaligus ubah status pencairan #PSK-${livePasokan.id} menjadi Sudah Dicairkan?',
                                              style: TextStyle(
                                                color:
                                                    warnaTeksSekunder(dlgCtx),
                                              ),
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(dlgCtx, false),
                                                child: const Text('Upload Saja'),
                                              ),
                                              ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: hijau,
                                                  foregroundColor: Colors.white,
                                                ),
                                                onPressed: () =>
                                                    Navigator.pop(dlgCtx, true),
                                                child: const Text(
                                                  'Ya, Tandai Cair',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ) ??
                                        false;
                                  }

                                  final err = await data.simpanBuktiCair(
                                    livePasokan,
                                    hasil.hapusFoto ? null : hasil.dataUri,
                                    tandaiCair: tandaiCair,
                                  );
                                  if (!context.mounted) return;
                                  await GlassFeedbackDialog.show(
                                    context,
                                    isSuccess: err == null,
                                    title: err == null
                                        ? (hasil.hapusFoto
                                            ? 'Bukti Dihapus'
                                            : 'Bukti Pencairan Tersimpan')
                                        : 'Gagal Menyimpan Bukti',
                                    message: err ??
                                        (hasil.hapusFoto
                                            ? 'Bukti pencairan dana telah dihapus.'
                                            : 'Bukti transfer berhasil disimpan ke Firestore dan dapat dilihat oleh Mitra Panen.'),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),
                    if (isAdmin) ...[
                      GlassPrimaryButton(
                        label: 'Buka Rute Google Maps',
                        icon: Icons.directions_rounded,
                        warna: const Color(0xFF3A86FF),
                        onPressed: () => _bukaGoogleMaps(
                          context,
                          lat: livePasokan.latitude,
                          lng: livePasokan.longitude,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    GlassPrimaryButton(
                      label: 'Kirim via WhatsApp',
                      icon: Icons.chat_rounded,
                      warna: hijau,
                      onPressed: () async {
                        String? noHpPetani;
                        if (livePasokan.petaniUid != null &&
                            livePasokan.petaniUid!.isNotEmpty) {
                          try {
                            final doc = await FirebaseFirestore.instance
                                .collection('users')
                                .doc(livePasokan.petaniUid)
                                .get();
                            noHpPetani = doc.data()?['noHp'] as String?;
                          } catch (_) {}
                        }
                        if (!context.mounted) return;
                        await _bukaWhatsApp(
                          context,
                          noHp: noHpPetani,
                          teks: data.buatNotaPasokan(livePasokan),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      borderRadius: 18,
                      onTap: () {
                        Clipboard.setData(
                          ClipboardData(
                            text: data.buatNotaPasokan(livePasokan),
                          ),
                        );
                        GlassFeedbackDialog.show(
                          context,
                          isSuccess: true,
                          title: 'Nota Disalin',
                          message:
                              'Teks nota setoran #PSK-${livePasokan.id} telah disalin ke clipboard.',
                        );
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.copy_rounded, color: teksUtama, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Salin Nota ke Clipboard',
                            style: TextStyle(
                              color: teksUtama,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                TopHeaderFade(height: headerH),
              ],
            ),
          ),
        );
      },
    );
  }
}

class DetailPesananPage extends StatelessWidget {
  final PesananRestoran pesanan;
  final bool isAdmin;

  const DetailPesananPage({
    super.key,
    required this.pesanan,
    this.isAdmin = false,
  });

  @override
  Widget build(BuildContext context) {
    final headerH = MediaQuery.of(context).padding.top + kToolbarHeight;

    return AnimatedBuilder(
      animation: DataSaungLobster.instance,
      builder: (context, _) {
        final data = DataSaungLobster.instance;
        final livePesanan = data.pesanan.firstWhere(
          (o) => o.docId == pesanan.docId,
          orElse: () => pesanan,
        );
        final teksUtama = warnaTeksUtama(context);
        final teksSekunder = warnaTeksSekunder(context);
        final warnaKirim = livePesanan.statusKirim == 'Selesai'
            ? hijau
            : livePesanan.statusKirim == 'Dikirim'
                ? const Color(0xFF3A86FF)
                : emas;
        final jarakKm = data.jarakDariGudang(
          livePesanan.latitude,
          livePesanan.longitude,
        );
        final menit = data.estimasiMenit(jarakKm);

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(title: const Text('Detail Pesanan')),
          body: LiquidBackground(
            child: Stack(
              children: [
                ListView(
                  padding: EdgeInsets.fromLTRB(18, headerH + 10, 18, 32),
                  children: [
                    GlassCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '#ORD-${pesanan.id}',
                                style: TextStyle(
                                  color: teksUtama,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Wrap(
                                spacing: 6,
                                children: [
                                  badgeStatus(
                                    context,
                                    livePesanan.statusKirim,
                                    warnaKirim,
                                  ),
                                  badgeStatus(
                                    context,
                                    livePesanan.isLunas ? 'Lunas' : 'Tempo',
                                    livePesanan.isLunas ? hijau : merah,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Divider(
                            height: 26,
                            color: teksSekunder.withValues(alpha: 0.2),
                          ),
                          _barisInfo(context, 'Pelanggan', pesanan.namaRestoran),
                          _barisInfo(context, 'WhatsApp', pesanan.noHp),
                          _barisInfo(context, 'Alamat', pesanan.alamat),
                          if (isAdmin)
                            _barisInfo(
                              context,
                              'Jarak Kirim',
                              '${jarakKm.toStringAsFixed(1)} km (±$menit mnt)',
                              warnaNilai: merah,
                              tebal: true,
                            ),
                          _barisInfo(context, 'Tanggal Order', pesanan.tanggal),
                          _barisInfo(
                            context,
                            'Metode Bayar',
                            pesanan.metodePembayaran,
                          ),
                          Divider(
                            height: 24,
                            color: teksSekunder.withValues(alpha: 0.2),
                          ),
                          _barisInfo(context, 'Produk', pesanan.kategori),
                          _barisInfo(context, 'Kondisi', pesanan.kondisiOrder),
                          _barisInfo(
                            context,
                            'Berat',
                            '${pesanan.beratKg} kg',
                          ),
                          _barisInfo(
                            context,
                            'Harga / kg',
                            rupiah(pesanan.hargaJualPerKg),
                          ),
                          _barisInfo(
                            context,
                            'Subtotal Produk',
                            rupiah(pesanan.subtotalProduk),
                          ),
                          _barisInfo(
                            context,
                            'Kemasan',
                            pesanan.biayaKemasan <= 0
                                ? '${pesanan.jenisKemasan} (GRATIS)'
                                : '${pesanan.jenisKemasan} (${rupiah(pesanan.biayaKemasan)})',
                            warnaNilai: pesanan.biayaKemasan <= 0 ? hijau : null,
                          ),
                          if (pesanan.garansiHidup) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: hijau.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: hijau.withValues(alpha: 0.45),
                                ),
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.verified_user_rounded,
                                    color: hijau,
                                    size: 18,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Garansi 100% Lobster Hidup sampai lokasi pengiriman (termasuk kemasan Kardus Gratis).',
                                      style: TextStyle(
                                        color: hijau,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          Divider(
                            height: 24,
                            color: teksSekunder.withValues(alpha: 0.2),
                          ),
                          _barisInfo(
                            context,
                            'Total Tagihan',
                            rupiah(pesanan.totalHarga),
                            tebal: true,
                            warnaNilai: merah,
                          ),
                          Divider(
                            height: 24,
                            color: teksSekunder.withValues(alpha: 0.2),
                          ),
                          _barisInfo(
                            context,
                            'Catatan',
                            pesanan.catatan ?? 'Tidak ada catatan',
                          ),
                        ],
                      ),
                    ),

                    if (isAdmin) ...[
                      const SizedBox(height: 14),
                      // Ringkasan Profit HPP Khusus Admin
                      GlassCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Analisis Keuntungan Order (Internal Admin)',
                              style: TextStyle(
                                color: teksUtama,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _barisInfo(
                              context,
                              'Modal HPP (${rupiah(pesanan.hargaBeliModalPerKg)}/kg)',
                              rupiah(pesanan.modalProduk),
                            ),
                            _barisInfo(
                              context,
                              'Laba Order Ini',
                              '+${rupiah(pesanan.labaOrder)}',
                              tebal: true,
                              warnaNilai: hijau,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      GlassCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Status Pengiriman',
                              style: TextStyle(
                                color: teksUtama,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              children:
                                  ['Disortir', 'Dikirim', 'Selesai'].map((s) {
                                return ChoiceChip(
                                  label: Text(s),
                                  selected: livePesanan.statusKirim == s,
                                  onSelected: (_) async {
                                    final err = await data.ubahStatusKirim(
                                      livePesanan,
                                      s,
                                    );
                                    if (!context.mounted) return;
                                    await GlassFeedbackDialog.show(
                                      context,
                                      isSuccess: err == null,
                                      title: err == null
                                          ? 'Status Pengiriman Diperbarui'
                                          : 'Gagal Memperbarui',
                                      message: err ??
                                          'Status order #ORD-${livePesanan.id} kini "$s".',
                                    );
                                  },
                                );
                              }).toList(),
                            ),
                            Divider(
                              height: 24,
                              color: teksSekunder.withValues(alpha: 0.2),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                'Pembayaran Lunas',
                                style: TextStyle(
                                  color: teksUtama,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                livePesanan.isLunas
                                    ? 'Sudah dibayar via ${livePesanan.metodePembayaran}'
                                    : 'Belum lunas (${livePesanan.metodePembayaran})',
                                style: TextStyle(
                                  color: teksSekunder,
                                  fontSize: 12,
                                ),
                              ),
                              value: livePesanan.isLunas,
                              activeThumbColor: hijau,
                              onChanged: (val) async {
                                final err = await data.ubahStatusLunas(
                                  livePesanan,
                                  val,
                                );
                                if (!context.mounted) return;
                                await GlassFeedbackDialog.show(
                                  context,
                                  isSuccess: err == null,
                                  title: err == null
                                      ? (val
                                          ? 'Pembayaran Lunas'
                                          : 'Status Tempo')
                                      : 'Gagal Memperbarui',
                                  message: err ??
                                      (val
                                          ? 'Order #ORD-${livePesanan.id} ditandai LUNAS.'
                                          : 'Order #ORD-${livePesanan.id} ditandai belum lunas / tempo.'),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                    // KARTU BUKTI PEMBAYARAN (UPLOAD TRANSFER / QRIS + ZOOM FULLSCREEN)
                    const SizedBox(height: 16),
                    GlassCard(
                      padding: const EdgeInsets.all(16),
                      borderRadius: 22,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Bukti Pembayaran',
                                style: TextStyle(
                                  color: teksUtama,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.5,
                                ),
                              ),
                              badgeStatus(
                                context,
                                (livePesanan.buktiBayarUrl != null &&
                                        livePesanan.buktiBayarUrl!.isNotEmpty)
                                    ? 'Terunggah'
                                    : 'Belum Ada',
                                (livePesanan.buktiBayarUrl != null &&
                                        livePesanan.buktiBayarUrl!.isNotEmpty)
                                    ? hijau
                                    : emas,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (livePesanan.buktiBayarUrl != null &&
                              livePesanan.buktiBayarUrl!.isNotEmpty) ...[
                            GestureDetector(
                              onTap: () => showFullscreenPhotoDialog(
                                context,
                                source: livePesanan.buktiBayarUrl!,
                                title:
                                    'Bukti Pembayaran #ORD-${livePesanan.id}',
                              ),
                              child: Stack(
                                children: [
                                  AdaptivePhotoView(
                                    source: livePesanan.buktiBayarUrl,
                                    height: 165,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  Positioned(
                                    bottom: 8,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        color:
                                            Colors.black.withValues(alpha: 0.6),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.zoom_in_rounded,
                                            color: Colors.white,
                                            size: 13,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Zoom',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 10.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ] else ...[
                            Text(
                              'Unggah tangkapan layar / foto bukti Transfer Bank atau QRIS untuk mempercepat verifikasi lunas.',
                              style: TextStyle(
                                color: teksSekunder,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          GlassPrimaryButton(
                            label: (livePesanan.buktiBayarUrl != null &&
                                    livePesanan.buktiBayarUrl!.isNotEmpty)
                                ? 'Ganti Bukti Transfer / QRIS'
                                : 'Upload Bukti Transfer / QRIS',
                            icon: Icons.receipt_long_rounded,
                            onPressed: () async {
                              final hasil = await MediaLocationService.instance
                                  .pilihSumberFoto(
                                context,
                                sudahAdaFoto:
                                    livePesanan.buktiBayarUrl != null &&
                                        livePesanan.buktiBayarUrl!.isNotEmpty,
                                judul: 'Upload Bukti Transfer / QRIS',
                              );
                              if (hasil == null || !context.mounted) return;
                              if (hasil.errorMessage != null) {
                                await GlassFeedbackDialog.show(
                                  context,
                                  isSuccess: false,
                                  title: 'Gagal Memuat Foto',
                                  message: hasil.errorMessage!,
                                );
                                return;
                              }

                              final err = await data.simpanBuktiBayar(
                                livePesanan,
                                hasil.hapusFoto ? null : hasil.dataUri,
                              );
                              if (!context.mounted) return;
                              await GlassFeedbackDialog.show(
                                context,
                                isSuccess: err == null,
                                title: err == null
                                    ? (hasil.hapusFoto
                                        ? 'Bukti Dihapus'
                                        : 'Bukti Pembayaran Terkirim')
                                    : 'Gagal Menyimpan Bukti',
                                message: err ??
                                    (hasil.hapusFoto
                                        ? 'Bukti pembayaran telah dihapus.'
                                        : 'Bukti transfer/QRIS #ORD-${livePesanan.id} berhasil disimpan ke Firestore.'),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),
                    if (isAdmin) ...[
                      GlassPrimaryButton(
                        label: 'Buka Rute Google Maps',
                        icon: Icons.directions_rounded,
                        warna: const Color(0xFF3A86FF),
                        onPressed: () => _bukaGoogleMaps(
                          context,
                          lat: livePesanan.latitude,
                          lng: livePesanan.longitude,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    GlassPrimaryButton(
                      label: 'Kirim via WhatsApp',
                      icon: Icons.chat_rounded,
                      warna: hijau,
                      onPressed: () => _bukaWhatsApp(
                        context,
                        noHp: livePesanan.noHp,
                        teks: data.buatNotaPesanan(livePesanan),
                      ),
                    ),
                    const SizedBox(height: 10),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      borderRadius: 18,
                      onTap: () {
                        Clipboard.setData(
                          ClipboardData(
                            text: data.buatNotaPesanan(livePesanan),
                          ),
                        );
                        GlassFeedbackDialog.show(
                          context,
                          isSuccess: true,
                          title: 'Invoice Disalin',
                          message:
                              'Invoice #ORD-${livePesanan.id} berhasil disalin ke clipboard.',
                        );
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.copy_rounded, color: teksUtama, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Salin Invoice ke Clipboard',
                            style: TextStyle(
                              color: teksUtama,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                TopHeaderFade(height: headerH),
              ],
            ),
          ),
        );
      },
    );
  }
}

Widget _barisInfo(
  BuildContext context,
  String label,
  String nilai, {
  bool tebal = false,
  Color? warnaNilai,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 132,
          child: Text(
            label,
            style: TextStyle(color: warnaTeksSekunder(context), fontSize: 13),
          ),
        ),
        Expanded(
          child: Text(
            nilai,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontWeight: tebal ? FontWeight.bold : FontWeight.w500,
              fontSize: tebal ? 15 : 13,
              color: warnaNilai ?? warnaTeksUtama(context),
            ),
          ),
        ),
      ],
    ),
  );
}