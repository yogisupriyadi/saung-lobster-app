import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:saunglobster/models/pasokan.dart';
import 'package:saunglobster/models/pesanan_restoran.dart';
import 'package:saunglobster/screens/chat_pages.dart';
import 'package:saunglobster/services/media_location_service.dart';
import 'package:saunglobster/services/pdf_report_service.dart';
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

Future<void> _bukaRuangChatTransaksi(
  BuildContext context, {
  required bool isAdmin,
  required String? partnerUid,
  required String partnerName,
  required String partnerRole,
  required String refTransaksiId,
}) async {
  final data = DataSaungLobster.instance;
  final akunAktif = data.akunAktif;

  if (isAdmin) {
    if (partnerUid == null || partnerUid.trim().isEmpty) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'UID Mitra Tidak Ditemukan',
        message:
            'Data transaksi lama ini belum memiliki UID mitra untuk membuka ruang chat in-app.',
      );
      return;
    }
    String? partnerPhoto;
    for (final a in data.daftarAkun) {
      if (a.id == partnerUid) {
        partnerPhoto = a.photoUrl;
        break;
      }
    }
    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RuangChatPage(
          partnerUid: partnerUid,
          partnerName: partnerName,
          partnerRole: partnerRole,
          partnerPhotoUrl: partnerPhoto,
          initialRefTransaksiId: refTransaksiId,
        ),
      ),
    );
  } else {
    if (akunAktif == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RuangChatPage(
          partnerUid: akunAktif.id,
          partnerName: akunAktif.nama,
          partnerRole: akunAktif.peran,
          partnerPhotoUrl: akunAktif.photoUrl,
          initialRefTransaksiId: refTransaksiId,
        ),
      ),
    );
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

                    if (isAdmin && livePasokan.status == 'Menunggu') ...[
                      const SizedBox(height: 16),
                      _KartuAccTimbanganDetail(pasokan: livePasokan),
                    ],

                    if (isAdmin && livePasokan.status == 'Diterima') ...[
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
                                  'Pencairan Dana Mitra',
                                  style: TextStyle(
                                    color: teksUtama,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.5,
                                  ),
                                ),
                                badgeStatus(
                                  context,
                                  livePasokan.danaDicairkan
                                      ? 'Sudah Cair'
                                      : 'Menunggu Cair',
                                  livePasokan.danaDicairkan ? hijau : emas,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              livePasokan.danaDicairkan
                                  ? 'Dana ${rupiah(livePasokan.totalBayar)} sudah dicairkan via ${livePasokan.metodePencairan}.'
                                  : 'Geser tombol di bawah setelah dana ${rupiah(livePasokan.totalBayar)} dikirim ke ${livePasokan.rekeningTujuan ?? livePasokan.metodePencairan}.',
                              style: TextStyle(
                                color: teksSekunder,
                                fontSize: 12,
                              ),
                            ),
                            if (!livePasokan.danaDicairkan) ...[
                              const SizedBox(height: 14),
                              GlassSlideToConfirm(
                                label: 'Geser untuk Cairkan Dana',
                                accentColor: emas,
                                onConfirmed: () async {
                                  final err = await data.cairkanDanaPetani(
                                    livePasokan,
                                    true,
                                  );
                                  if (!context.mounted) return;
                                  await GlassFeedbackDialog.show(
                                    context,
                                    isSuccess: err == null,
                                    title: err == null
                                        ? 'Dana Dicairkan'
                                        : 'Gagal Mencairkan',
                                    message: err ??
                                        'Dana ${rupiah(livePasokan.totalBayar)} untuk ${livePasokan.namaPetani} berhasil ditandai cair.',
                                  );
                                },
                              ),
                            ],
                          ],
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
                    GlassPrimaryButton(
                      label: isAdmin ? 'Chat Mitra Panen' : 'Chat Admin',
                      icon: Icons.forum_rounded,
                      warna: const Color(0xFF9B5DE5),
                      onPressed: () => _bukaRuangChatTransaksi(
                        context,
                        isAdmin: isAdmin,
                        partnerUid: livePasokan.petaniUid,
                        partnerName: livePasokan.namaPetani,
                        partnerRole: 'Petani',
                        refTransaksiId: '#PSK-${livePasokan.id}',
                      ),
                    ),
                    const SizedBox(height: 10),
                    GlassPrimaryButton(
                      label: 'Export Bukti Setor Panen (PDF)',
                      icon: Icons.picture_as_pdf_rounded,
                      warna: merah,
                      onPressed: () async {
                        try {
                          await PdfReportService.instance
                              .cetakBuktiSetorPanenPdf(livePasokan);
                        } catch (e) {
                          if (context.mounted) {
                            await GlassFeedbackDialog.show(
                              context,
                              isSuccess: false,
                              title: 'Gagal Export PDF',
                              message:
                                  'Tidak dapat membuat Bukti Setor PDF saat ini. ($e)',
                            );
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 10),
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
                                  if (badgeStatusJatuhTempo(
                                        context,
                                        livePesanan.jatuhTempo,
                                        livePesanan.isLunas,
                                      ) !=
                                      null)
                                    badgeStatusJatuhTempo(
                                      context,
                                      livePesanan.jatuhTempo,
                                      livePesanan.isLunas,
                                    )!,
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
                          if (livePesanan.jatuhTempo != null &&
                              !livePesanan.isLunas)
                            _barisInfo(
                              context,
                              'Jatuh Tempo',
                              DateFormat('dd MMM yyyy')
                                  .format(livePesanan.jatuhTempo!),
                              warnaNilai: DateTime.now()
                                      .isAfter(livePesanan.jatuhTempo!)
                                  ? merah
                                  : emas,
                              tebal: true,
                            ),
                          if (livePesanan.konfirmasiTerimaAt != null)
                            _barisInfo(
                              context,
                              'Diterima Pada',
                              DateFormat('dd MMM yyyy, HH:mm')
                                  .format(livePesanan.konfirmasiTerimaAt!),
                              warnaNilai: hijau,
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
                              runSpacing: 6,
                              children: ['Disortir', 'Dikirim', 'Tiba', 'Selesai']
                                  .map((s) {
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
                    // KONFIRMASI TERIMA & KLAIM GARANSI HIDUP (DoA) UNTUK RESTORAN
                    if (!isAdmin &&
                        (livePesanan.statusKirim == 'Dikirim' ||
                            livePesanan.statusKirim == 'Tiba')) ...[
                      const SizedBox(height: 16),
                      GlassCard(
                        padding: const EdgeInsets.all(16),
                        borderRadius: 22,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Konfirmasi Penerimaan & Garansi Hidup',
                              style: TextStyle(
                                color: teksUtama,
                                fontWeight: FontWeight.bold,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Periksa kondisi lobster saat kurir tiba. Konfirmasi jika sehat atau ajukan klaim DoA bila ada lobster mati.',
                              style: TextStyle(
                                color: teksSekunder,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 14),
                            GlassPrimaryButton(
                              label: 'Konfirmasi Pesanan Diterima (Sehat)',
                              icon: Icons.verified_rounded,
                              warna: hijau,
                              onPressed: () async {
                                final err = await data
                                    .konfirmasiTerimaPesanan(livePesanan);
                                if (!context.mounted) return;
                                await GlassFeedbackDialog.show(
                                  context,
                                  isSuccess: err == null,
                                  title: err == null
                                      ? 'Pesanan Selesai'
                                      : 'Gagal Konfirmasi',
                                  message: err ??
                                      'Terima kasih! Pesanan #ORD-${livePesanan.id} telah dikonfirmasi diterima dalam kondisi sehat.',
                                );
                              },
                            ),
                            if (livePesanan.statusKlaimDoa == 'Tidak Ada' ||
                                livePesanan.statusKlaimDoa == 'Ditolak') ...[
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: merah,
                                  side: BorderSide(
                                    color: merah.withValues(alpha: 0.65),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                ),
                                onPressed: () =>
                                    _bukaSheetKlaimDoa(context, livePesanan),
                                icon: const Icon(
                                  Icons.report_problem_outlined,
                                  size: 19,
                                ),
                                label: const Text(
                                  'Lapor Garansi Hidup (DoA)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],

                    // KARTU STATUS & TINJAUAN KLAIM GARANSI HIDUP (DoA)
                    if (livePesanan.statusKlaimDoa != 'Tidak Ada') ...[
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
                                  'Klaim Garansi Hidup (DoA)',
                                  style: TextStyle(
                                    color: teksUtama,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.5,
                                  ),
                                ),
                                badgeStatus(
                                  context,
                                  livePesanan.statusKlaimDoa,
                                  livePesanan.statusKlaimDoa == 'Disetujui'
                                      ? hijau
                                      : livePesanan.statusKlaimDoa == 'Ditolak'
                                          ? merah
                                          : emas,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            _barisInfo(
                              context,
                              'Berat Mati (DoA)',
                              '${(livePesanan.beratMatiKg ?? 0).toStringAsFixed(1)} kg',
                              warnaNilai: merah,
                              tebal: true,
                            ),
                            _barisInfo(
                              context,
                              'Keterangan',
                              livePesanan.catatanDoa ?? '-',
                            ),
                            if (livePesanan.fotoDoaUrl != null &&
                                livePesanan.fotoDoaUrl!.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              GestureDetector(
                                onTap: () => showFullscreenPhotoDialog(
                                  context,
                                  source: livePesanan.fotoDoaUrl!,
                                  title: 'Bukti Klaim DoA #ORD-${livePesanan.id}',
                                ),
                                child: Stack(
                                  children: [
                                    AdaptivePhotoView(
                                      source: livePesanan.fotoDoaUrl,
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
                                              'Zoom Bukti',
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
                            ],
                            if (isAdmin &&
                                livePesanan.statusKlaimDoa == 'Diajukan') ...[
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: GlassPrimaryButton(
                                      label: 'Setujui Klaim',
                                      icon: Icons.check_circle_outline_rounded,
                                      warna: hijau,
                                      onPressed: () async {
                                        final err = await data.prosesKlaimDoa(
                                          livePesanan,
                                          disetujui: true,
                                        );
                                        if (!context.mounted) return;
                                        await GlassFeedbackDialog.show(
                                          context,
                                          isSuccess: err == null,
                                          title: err == null
                                              ? 'Klaim DoA Disetujui'
                                              : 'Gagal Memproses',
                                          message: err ??
                                              'Klaim Garansi Hidup untuk #ORD-${livePesanan.id} telah disetujui.',
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: GlassPrimaryButton(
                                      label: 'Tolak Klaim',
                                      icon: Icons.cancel_outlined,
                                      warna: merah,
                                      onPressed: () async {
                                        final err = await data.prosesKlaimDoa(
                                          livePesanan,
                                          disetujui: false,
                                        );
                                        if (!context.mounted) return;
                                        await GlassFeedbackDialog.show(
                                          context,
                                          isSuccess: err == null,
                                          title: err == null
                                              ? 'Klaim DoA Ditolak'
                                              : 'Gagal Memproses',
                                          message: err ??
                                              'Klaim Garansi Hidup untuk #ORD-${livePesanan.id} telah ditolak.',
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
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
                    GlassPrimaryButton(
                      label: isAdmin ? 'Chat Mitra Restoran' : 'Chat Admin',
                      icon: Icons.forum_rounded,
                      warna: const Color(0xFF9B5DE5),
                      onPressed: () => _bukaRuangChatTransaksi(
                        context,
                        isAdmin: isAdmin,
                        partnerUid: livePesanan.restoranUid,
                        partnerName: livePesanan.namaRestoran,
                        partnerRole: 'Restoran',
                        refTransaksiId: '#ORD-${livePesanan.id}',
                      ),
                    ),
                    const SizedBox(height: 10),
                    GlassPrimaryButton(
                      label: 'Export Invoice Resmi (PDF)',
                      icon: Icons.picture_as_pdf_rounded,
                      warna: merah,
                      onPressed: () async {
                        try {
                          await PdfReportService.instance
                              .cetakInvoicePesananPdf(livePesanan);
                        } catch (e) {
                          if (context.mounted) {
                            await GlassFeedbackDialog.show(
                              context,
                              isSuccess: false,
                              title: 'Gagal Export PDF',
                              message:
                                  'Tidak dapat membuat Invoice PDF saat ini. ($e)',
                            );
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 10),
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

/// Kartu ACC & Timbangan langsung di DetailPasokanPage dengan GlassSlideToConfirm
class _KartuAccTimbanganDetail extends StatefulWidget {
  final Pasokan pasokan;

  const _KartuAccTimbanganDetail({required this.pasokan});

  @override
  State<_KartuAccTimbanganDetail> createState() =>
      _KartuAccTimbanganDetailState();
}

class _KartuAccTimbanganDetailState extends State<_KartuAccTimbanganDetail> {
  late final TextEditingController _beratCtrl;

  @override
  void initState() {
    super.initState();
    _beratCtrl = TextEditingController(text: widget.pasokan.jumlah.toString());
  }

  @override
  void dispose() {
    _beratCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final teksUtama = warnaTeksUtama(context);
    final teksSekunder = warnaTeksSekunder(context);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Verifikasi Timbangan Panen',
            style: TextStyle(
              color: teksUtama,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Masukkan berat hasil sortir aktual lalu geser untuk ACC & menambah stok gudang secara atomik.',
            style: TextStyle(color: teksSekunder, fontSize: 12),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _beratCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(color: teksUtama),
            decoration: glassInputDecoration(
              context,
              label: 'Berat aktual diterima (kg)',
              icon: Icons.scale_outlined,
            ),
          ),
          const SizedBox(height: 14),
          GlassSlideToConfirm(
            label: 'Geser untuk ACC Timbangan',
            accentColor: hijau,
            onConfirmed: () async {
              final berat = double.tryParse(
                _beratCtrl.text.trim().replaceAll(',', '.'),
              );
              if (berat == null || berat <= 0) {
                await GlassFeedbackDialog.show(
                  context,
                  isSuccess: false,
                  title: 'Berat Tidak Valid',
                  message: 'Masukkan angka berat timbangan lebih dari 0 kg.',
                );
                return;
              }
              final err = await DataSaungLobster.instance
                  .terimaPasokan(widget.pasokan, berat);
              if (!context.mounted) return;
              await GlassFeedbackDialog.show(
                context,
                isSuccess: err == null,
                title: err == null ? 'Panen Diterima' : 'Gagal ACC Panen',
                message: err ??
                    'Timbangan ${berat.toStringAsFixed(1)} kg (${widget.pasokan.kategori}) berhasil diverifikasi & stok gudang otomatis bertambah.',
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet pengajuan Klaim Garansi Hidup (DoA) dengan wajib foto Base64
void _bukaSheetKlaimDoa(BuildContext context, PesananRestoran order) {
  final beratCtrl = TextEditingController();
  final catatanCtrl = TextEditingController();
  String? fotoDoaBase64;
  bool sedangKirim = false;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: warnaModalSheet(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (innerContext, setSheetState) {
          final teksUtama = warnaTeksUtama(innerContext);
          final teksSekunder = warnaTeksSekunder(innerContext);

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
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
                    'Lapor Garansi Hidup (DoA)',
                    style: TextStyle(
                      color: teksUtama,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Order #ORD-${order.id} (${order.kategori} • ${order.beratKg.toStringAsFixed(1)} kg). Lampirkan foto bukti lobster mati agar klaim dapat ditinjau Admin.',
                    style: TextStyle(color: teksSekunder, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: beratCtrl,
                    enabled: !sedangKirim,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(color: teksUtama),
                    decoration: glassInputDecoration(
                      innerContext,
                      label: 'Berat Lobster Mati (kg)',
                      hint: 'Maksimal ${order.beratKg.toStringAsFixed(1)} kg',
                      icon: Icons.scale_outlined,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: catatanCtrl,
                    enabled: !sedangKirim,
                    maxLines: 2,
                    style: TextStyle(color: teksUtama),
                    decoration: glassInputDecoration(
                      innerContext,
                      label: 'Catatan Kondisi Saat Tiba',
                      hint: 'Misal: 0.5 kg tidak bergerak saat kemasan dibuka',
                      icon: Icons.notes_outlined,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Foto Bukti Klaim DoA (Wajib)',
                    style: TextStyle(
                      color: teksUtama,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (fotoDoaBase64 != null) ...[
                    Stack(
                      children: [
                        AdaptivePhotoView(
                          source: fotoDoaBase64,
                          height: 145,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: sedangKirim
                                ? null
                                : () =>
                                    setSheetState(() => fotoDoaBase64 = null),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 16,
                      ),
                      borderRadius: 16,
                      onTap: sedangKirim
                          ? null
                          : () async {
                              final hasil = await MediaLocationService.instance
                                  .pilihSumberFoto(
                                innerContext,
                                sudahAdaFoto: false,
                                judul: 'Foto Bukti Klaim DoA',
                              );
                              if (hasil == null || !innerContext.mounted) {
                                return;
                              }
                              if (hasil.errorMessage != null) {
                                await GlassFeedbackDialog.show(
                                  innerContext,
                                  isSuccess: false,
                                  title: 'Gagal Memuat Foto',
                                  message: hasil.errorMessage!,
                                );
                                return;
                              }
                              setSheetState(
                                () => fotoDoaBase64 = hasil.dataUri,
                              );
                            },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.add_a_photo_rounded,
                            color: merah,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Ambil / Pilih Foto Bukti DoA',
                            style: TextStyle(
                              color: teksUtama,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  GlassPrimaryButton(
                    label: 'Kirim Klaim Garansi Hidup',
                    icon: Icons.send_rounded,
                    isLoading: sedangKirim,
                    onPressed: sedangKirim
                        ? null
                        : () async {
                            final beratMati = double.tryParse(
                                  beratCtrl.text.trim().replaceAll(',', '.'),
                                ) ??
                                0;
                            if (beratMati <= 0 || beratMati > order.beratKg) {
                              await GlassFeedbackDialog.show(
                                innerContext,
                                isSuccess: false,
                                title: 'Berat Tidak Valid',
                                message:
                                    'Masukkan berat mati > 0 kg dan maksimal ${order.beratKg.toStringAsFixed(1)} kg.',
                              );
                              return;
                            }
                            if (fotoDoaBase64 == null ||
                                fotoDoaBase64!.isEmpty) {
                              await GlassFeedbackDialog.show(
                                innerContext,
                                isSuccess: false,
                                title: 'Foto Wajib Dilampirkan',
                                message:
                                    'Silakan ambil atau pilih foto bukti kondisi lobster terlebih dahulu.',
                              );
                              return;
                            }

                            setSheetState(() => sedangKirim = true);
                            final err =
                                await DataSaungLobster.instance.ajukanKlaimDoa(
                              order: order,
                              beratMatiKg: beratMati,
                              catatan: catatanCtrl.text,
                              fotoDoaUrl: fotoDoaBase64!,
                            );
                            if (!sheetContext.mounted) return;
                            setSheetState(() => sedangKirim = false);

                            if (err != null) {
                              await GlassFeedbackDialog.show(
                                innerContext,
                                isSuccess: false,
                                title: 'Gagal Mengajukan Klaim',
                                message: err,
                              );
                              return;
                            }

                            Navigator.pop(sheetContext);
                            if (context.mounted) {
                              await GlassFeedbackDialog.show(
                                context,
                                isSuccess: true,
                                title: 'Klaim DoA Terkirim',
                                message:
                                    'Laporan Garansi Hidup (${beratMati.toStringAsFixed(1)} kg) telah dikirim ke Admin SaungLobster untuk segera ditinjau.',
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
}