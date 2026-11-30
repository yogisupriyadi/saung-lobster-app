import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:saunglobster/models/stock_batch.dart';
import 'package:saunglobster/services/batch_qr_service.dart';
import 'package:saunglobster/state/data_saung_lobster.dart';
import 'package:saunglobster/widgets/komponen_ui.dart';

class ScanQrRestockPage extends StatefulWidget {
  /// Opsional: jika diisi, langsung membuka hasil lookup batch (misal dari Pos Timbang).
  final String? initialLookupInput;

  const ScanQrRestockPage({super.key, this.initialLookupInput});

  @override
  State<ScanQrRestockPage> createState() => _ScanQrRestockPageState();
}

class _ScanQrRestockPageState extends State<ScanQrRestockPage>
    with SingleTickerProviderStateMixin {
  late final MobileScannerController _scannerCtrl;
  late final AnimationController _laserCtrl;

  bool _sedangProses = false;
  String? _lastScannedRaw;
  DateTime? _lastScannedTime;

  @override
  void initState() {
    super.initState();
    _scannerCtrl = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
    _laserCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    if (widget.initialLookupInput != null &&
        widget.initialLookupInput!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _prosesKodeMasuk(widget.initialLookupInput!);
      });
    }
  }

  @override
  void dispose() {
    _laserCtrl.dispose();
    _scannerCtrl.dispose();
    super.dispose();
  }

  void _onBarcodeDetect(BarcodeCapture capture) {
    if (_sedangProses) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;

      final now = DateTime.now();
      if (_lastScannedRaw == raw &&
          _lastScannedTime != null &&
          now.difference(_lastScannedTime!).inSeconds < 3) {
        return;
      }
      _lastScannedRaw = raw;
      _lastScannedTime = now;
      _prosesKodeMasuk(raw);
      return;
    }
  }

  Future<void> _prosesKodeMasuk(String rawInput) async {
    if (_sedangProses) return;
    setState(() => _sedangProses = true);
    HapticFeedback.mediumImpact();

    try {
      final batch = await BatchQrService.instance.cariBatchDariInput(rawInput);
      if (!mounted) return;

      if (batch == null) {
        await GlassFeedbackDialog.show(
          context,
          isSuccess: false,
          title: 'Batch Tidak Ditemukan',
          message:
              'Kode "$rawInput" tidak terdaftar pada sistem Pos Timbang SaungLobster.',
        );
        return;
      }

      await _tampilkanSheetHasilScan(batch);
    } catch (e) {
      if (!mounted) return;
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Gagal Memeriksa Batch',
        message: 'Terjadi kendala saat membaca data Firestore: $e',
      );
    } finally {
      if (mounted) {
        setState(() => _sedangProses = false);
      }
    }
  }

  Future<void> _bukaInputManualSheet() async {
    final kodeCtrl = TextEditingController();
    bool sedangCari = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: warnaModalSheet(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (innerCtx, setSheetState) {
            final teksUtama = warnaTeksUtama(innerCtx);
            final teksSekunder = warnaTeksSekunder(innerCtx);

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(innerCtx).viewInsets.bottom + 24,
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
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: merah.withValues(alpha: 0.16),
                          border: Border.all(
                            color: merah.withValues(alpha: 0.4),
                          ),
                        ),
                        child: const Icon(
                          Icons.keyboard_alt_outlined,
                          color: merah,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Input Kode Batch Manual',
                              style: TextStyle(
                                color: teksUtama,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Cadangan jika pencahayaan gelap atau label rusak.',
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
                  const SizedBox(height: 16),
                  TextField(
                    controller: kodeCtrl,
                    enabled: !sedangCari,
                    textCapitalization: TextCapitalization.characters,
                    style: TextStyle(
                      color: teksUtama,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                    ),
                    decoration: glassInputDecoration(
                      innerCtx,
                      label: 'Kode Batch / Payload QR',
                      hint: 'Contoh: SLB-20261130-ABCD',
                      icon: Icons.qr_code_2_rounded,
                    ),
                  ),
                  const SizedBox(height: 16),
                  GlassPrimaryButton(
                    label: 'Periksa Kode Batch',
                    icon: Icons.search_rounded,
                    isLoading: sedangCari,
                    onPressed: sedangCari
                        ? null
                        : () async {
                            final kode = kodeCtrl.text.trim();
                            if (kode.isEmpty) {
                              await GlassFeedbackDialog.show(
                                innerCtx,
                                isSuccess: false,
                                title: 'Kode Masih Kosong',
                                message:
                                    'Masukkan kode batch seperti SLB-20261130-XXXX terlebih dahulu.',
                              );
                              return;
                            }
                            setSheetState(() => sedangCari = true);
                            Navigator.pop(sheetCtx);
                            await _prosesKodeMasuk(kode);
                          },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _tampilkanSheetHasilScan(StockBatch batch) async {
    final adminNama =
        DataSaungLobster.instance.akunAktif?.nama ?? 'Admin SaungLobster';
    final bisaRestock = batch.bisaDirestock;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: warnaModalSheet(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        final teksUtama = warnaTeksUtama(sheetCtx);
        final teksSekunder = warnaTeksSekunder(sheetCtx);
        final warnaStatus = batch.status == StockBatch.statusMasukStok
            ? hijau
            : batch.status == StockBatch.statusTerjual
                ? const Color(0xFF3A86FF)
                : emas;
        final tglTimbangStr =
            DateFormat('dd MMM yyyy, HH:mm').format(batch.tanggalTimbang);
        final tglRestockStr = batch.restockedAt != null
            ? DateFormat('dd MMM yyyy, HH:mm').format(batch.restockedAt!)
            : '-';

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: teksSekunder.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Header Status
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (bisaRestock ? hijau : emas)
                              .withValues(alpha: 0.16),
                          border: Border.all(
                            color: (bisaRestock ? hijau : emas)
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        child: Icon(
                          bisaRestock
                              ? Icons.inventory_2_rounded
                              : Icons.verified_user_rounded,
                          color: bisaRestock ? hijau : emas,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bisaRestock
                                  ? 'Batch Siap Masuk Stok'
                                  : 'Kartu Traceability Lobster',
                              style: TextStyle(
                                color: teksUtama,
                                fontSize: 17.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              batch.batchCode,
                              style: TextStyle(
                                color: merah,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      badgeStatus(sheetCtx, batch.status, warnaStatus),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Banner Peringatan Anti Double-Restock jika sudah Masuk Stok / Terjual
                  if (!bisaRestock) ...[
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: merah.withValues(alpha: 0.12),
                        border: Border.all(
                          color: merah.withValues(alpha: 0.40),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            color: merah,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Proteksi Anti Double-Restock Aktif',
                                  style: TextStyle(
                                    color: teksUtama,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Batch ini sudah berstatus "${batch.status}". Tombol restock dikunci permanen agar stok gudang 0% duplikasi. Berikut kartu asal-usul lengkapnya:',
                                  style: TextStyle(
                                    color: teksSekunder,
                                    fontSize: 11.8,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Kartu Detail Batch / Traceability
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    borderRadius: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    batch.namaKategori,
                                    style: TextStyle(
                                      color: teksUtama,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Asal: ${batch.namaPetani} • ${batch.kotaAsal}',
                                    style: TextStyle(
                                      color: teksSekunder,
                                      fontSize: 12.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                color: hijau.withValues(alpha: 0.16),
                                border: Border.all(
                                  color: hijau.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Text(
                                '${batch.beratKg.toStringAsFixed(1)} kg',
                                style: const TextStyle(
                                  color: hijau,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Divider(
                          height: 22,
                          color: teksSekunder.withValues(alpha: 0.2),
                        ),
                        _barisDetail(
                          sheetCtx,
                          'Kode Batch',
                          batch.batchCode,
                          tebal: true,
                        ),
                        _barisDetail(
                          sheetCtx,
                          'Petani / Sumber',
                          batch.namaPetani,
                        ),
                        _barisDetail(sheetCtx, 'Kota Asal', batch.kotaAsal),
                        _barisDetail(
                          sheetCtx,
                          'Waktu Timbang',
                          tglTimbangStr,
                        ),
                        _barisDetail(
                          sheetCtx,
                          'Grade / Catatan QC',
                          batch.catatanQc,
                          warnaNilai: hijau,
                          tebal: true,
                        ),
                        if (batch.supplyId != null &&
                            batch.supplyId!.isNotEmpty)
                          _barisDetail(
                            sheetCtx,
                            'Ref. Setoran',
                            batch.supplyId!,
                          ),
                        if (!bisaRestock) ...[
                          Divider(
                            height: 20,
                            color: teksSekunder.withValues(alpha: 0.2),
                          ),
                          _barisDetail(
                            sheetCtx,
                            'Masuk Gudang',
                            tglRestockStr,
                            warnaNilai: hijau,
                            tebal: true,
                          ),
                          _barisDetail(
                            sheetCtx,
                            'Diverifikasi Oleh',
                            batch.restockedBy ?? 'Admin SaungLobster',
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (bisaRestock) ...[
                    GlassSlideToConfirm(
                      label: 'Geser untuk Restock ke Gudang',
                      accentColor: hijau,
                      onConfirmed: () async {
                        final res = await BatchQrService.instance
                            .restockBatchAtomik(
                          batchId: batch.id,
                          adminNama: adminNama,
                        );
                        if (!sheetCtx.mounted) return;
                        Navigator.pop(sheetCtx);
                        if (!mounted) return;
                        await GlassFeedbackDialog.show(
                          context,
                          isSuccess: res.success,
                          title: res.success
                              ? 'Restock Gudang Berhasil!'
                              : 'Restock Ditolak',
                          message: res.success && res.stokBaruKategori != null
                              ? '${res.message}\nTotal stok ${batch.namaKategori} kini ${res.stokBaruKategori!.toStringAsFixed(1)} kg.'
                              : res.message,
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                  ] else ...[
                    GlassPrimaryButton(
                      label: 'Cetak Ulang Label QR (PDF 58mm)',
                      icon: Icons.print_rounded,
                      warna: merah,
                      onPressed: () async {
                        try {
                          await BatchQrService.instance
                              .cetakLabelQrPdf58mm(batch);
                        } catch (e) {
                          if (sheetCtx.mounted) {
                            await GlassFeedbackDialog.show(
                              sheetCtx,
                              isSuccess: false,
                              title: 'Gagal Membuat PDF',
                              message:
                                  'Tidak dapat mencetak label QR 58mm saat ini. ($e)',
                            );
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                  ],

                  TextButton(
                    onPressed: () => Navigator.pop(sheetCtx),
                    child: Text(
                      'Tutup & Scan QR Lainnya',
                      style: TextStyle(
                        color: teksSekunder,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _barisDetail(
    BuildContext context,
    String label,
    String nilai, {
    Color? warnaNilai,
    bool tebal = false,
  }) {
    final teksUtama = warnaTeksUtama(context);
    final teksSekunder = warnaTeksSekunder(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 124,
            child: Text(
              label,
              style: TextStyle(color: teksSekunder, fontSize: 12.2),
            ),
          ),
          Expanded(
            child: Text(
              nilai,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: warnaNilai ?? teksUtama,
                fontSize: 12.5,
                fontWeight: tebal ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = DataSaungLobster.instance.akunAktif?.peran == 'Admin';
    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Akses Terbatas')),
        body: LiquidBackground(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: GlassCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_rounded, color: merah, size: 42),
                    const SizedBox(height: 12),
                    Text(
                      'Fitur Khusus Admin',
                      style: TextStyle(
                        color: warnaTeksUtama(context),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Modul Scanner QR Restock hanya dapat digunakan oleh Admin Gudang SaungLobster.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: warnaTeksSekunder(context),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Kamera MobileScanner
          MobileScanner(
            controller: _scannerCtrl,
            onDetect: _onBarcodeDetect,
            errorBuilder: (context, error) {
              return Container(
                color: const Color(0xFF14090B),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(28),
                child: GlassCard(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.videocam_off_rounded,
                        color: merah,
                        size: 42,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Kamera Tidak Tersedia',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pastikan izin kamera diberikan, atau gunakan tombol Input Kode Batch Manual di bawah.\n(${error.errorCode.name})',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 12.2,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          // 2. Overlay bingkai pemindai Crimson Liquid Glass
          IgnorePointer(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scanBoxSize =
                    (constraints.maxWidth * 0.68).clamp(210.0, 290.0);
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: _ScannerOverlayPainter(
                        cutoutSize: scanBoxSize,
                      ),
                    ),
                    Center(
                      child: SizedBox(
                        width: scanBoxSize,
                        height: scanBoxSize,
                        child: Stack(
                          children: [
                            // Garis laser pemindai animasi
                            AnimatedBuilder(
                              animation: _laserCtrl,
                              builder: (context, _) {
                                final y =
                                    14 + (_laserCtrl.value * (scanBoxSize - 28));
                                return Positioned(
                                  top: y,
                                  left: 14,
                                  right: 14,
                                  child: Container(
                                    height: 2.4,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(2),
                                      gradient: const LinearGradient(
                                        colors: [
                                          Colors.transparent,
                                          merah,
                                          Colors.white,
                                          merah,
                                          Colors.transparent,
                                        ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: merah.withValues(alpha: 0.75),
                                          blurRadius: 10,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                            if (_sedangProses)
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  color: Colors.black.withValues(alpha: 0.45),
                                ),
                                alignment: Alignment.center,
                                child: const CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          // 3. Top Header Mengambang (Back + Judul + Flash/Senter)
          Positioned(
            top: topPad + 10,
            left: 16,
            right: 16,
            child: Row(
              children: [
                _tombolLingkaranKaca(
                  icon: Icons.arrow_back_ios_new_rounded,
                  tooltip: 'Kembali',
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: Colors.black.withValues(alpha: 0.45),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Scan QR Restock',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Anti Double-Restock & Traceability',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ValueListenableBuilder<MobileScannerState>(
                  valueListenable: _scannerCtrl,
                  builder: (context, state, _) {
                    final torchOn = state.torchState == TorchState.on;
                    return _tombolLingkaranKaca(
                      icon: torchOn
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      tooltip: torchOn ? 'Matikan Senter' : 'Nyalakan Senter',
                      aktif: torchOn,
                      onTap: () => _scannerCtrl.toggleTorch(),
                    );
                  },
                ),
              ],
            ),
          ),

          // 4. Bottom Panel Kaca (Panduan + Input Manual)
          Positioned(
            left: 18,
            right: 18,
            bottom: bottomPad + 20,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: const Color(0xCC1E1014),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: merah,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Arahkan kamera ke Label QR SaungLobster pada kotak / keranjang panen.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 12.2,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GlassPrimaryButton(
                    label: 'Input Kode Batch Manual',
                    icon: Icons.keyboard_rounded,
                    warna: merah,
                    onPressed: _sedangProses ? null : _bukaInputManualSheet,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tombolLingkaranKaca({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool aktif = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: aktif
                ? emas.withValues(alpha: 0.85)
                : Colors.black.withValues(alpha: 0.48),
            border: Border.all(
              color: aktif
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.25),
              width: 1.2,
            ),
          ),
          child: Icon(
            icon,
            color: aktif ? Colors.black : Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  final double cutoutSize;

  _ScannerOverlayPainter({required this.cutoutSize});

  @override
  void paint(Canvas canvas, Size size) {
    final overlayPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.56)
      ..style = PaintingStyle.fill;

    final left = (size.width - cutoutSize) / 2;
    final top = (size.height - cutoutSize) / 2;
    final cutoutRect = Rect.fromLTWH(left, top, cutoutSize, cutoutSize);
    final cutoutRRect = RRect.fromRectAndRadius(
      cutoutRect,
      const Radius.circular(24),
    );

    final fullPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final holePath = Path()..addRRect(cutoutRRect);
    final diffPath = Path.combine(PathOperation.difference, fullPath, holePath);
    canvas.drawPath(diffPath, overlayPaint);

    // Border kaca tipis di sekeliling kotak scan
    final framePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawRRect(cutoutRRect, framePaint);

    // 4 sudut siku Crimson terang
    final cornerPaint = Paint()
      ..color = merah
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    const len = 28.0;
    const r = 24.0;

    // Kiri Atas
    canvas.drawPath(
      Path()
        ..moveTo(left, top + len + r * 0.4)
        ..lineTo(left, top + r)
        ..arcToPoint(
          Offset(left + r, top),
          radius: const Radius.circular(r),
        )
        ..lineTo(left + len + r * 0.4, top),
      cornerPaint,
    );
    // Kanan Atas
    canvas.drawPath(
      Path()
        ..moveTo(left + cutoutSize - len - r * 0.4, top)
        ..lineTo(left + cutoutSize - r, top)
        ..arcToPoint(
          Offset(left + cutoutSize, top + r),
          radius: const Radius.circular(r),
        )
        ..lineTo(left + cutoutSize, top + len + r * 0.4),
      cornerPaint,
    );
    // Kiri Bawah
    canvas.drawPath(
      Path()
        ..moveTo(left, top + cutoutSize - len - r * 0.4)
        ..lineTo(left, top + cutoutSize - r)
        ..arcToPoint(
          Offset(left + r, top + cutoutSize),
          radius: const Radius.circular(r),
        )
        ..lineTo(left + len + r * 0.4, top + cutoutSize),
      cornerPaint,
    );
    // Kanan Bawah
    canvas.drawPath(
      Path()
        ..moveTo(left + cutoutSize - len - r * 0.4, top + cutoutSize)
        ..lineTo(left + cutoutSize - r, top + cutoutSize)
        ..arcToPoint(
          Offset(left + cutoutSize, top + cutoutSize - r),
          radius: const Radius.circular(r),
        )
        ..lineTo(left + cutoutSize, top + cutoutSize - len - r * 0.4),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerOverlayPainter oldDelegate) {
    return oldDelegate.cutoutSize != cutoutSize;
  }
}
