import 'dart:convert';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:saunglobster/models/stock_batch.dart';
import 'package:saunglobster/services/notification_service.dart';
import 'package:saunglobster/state/data_saung_lobster.dart';

class RestockResult {
  final bool success;
  final String message;
  final StockBatch? updatedBatch;
  final double? stokBaruKategori;

  const RestockResult({
    required this.success,
    required this.message,
    this.updatedBatch,
    this.stokBaruKategori,
  });
}

class BatchQrService {
  BatchQrService._();

  static final BatchQrService instance = BatchQrService._();

  static const String qrPrefix = 'SAUNGLOBSTER_BATCH:';
  static const String _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _batchesRef =>
      _db.collection('stock_batches');

  String generateBatchCode([DateTime? waktu]) {
    final now = waktu ?? DateTime.now();
    final tgl = DateFormat('yyyyMMdd').format(now);
    final rng = math.Random.secure();
    final suffix = List.generate(
      4,
      (_) => _codeChars[rng.nextInt(_codeChars.length)],
    ).join();
    return 'SLB-$tgl-$suffix';
  }

  ({String? batchId, String? batchCode}) parseQrInput(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return (batchId: null, batchCode: null);

    // 1. Format resmi: SAUNGLOBSTER_BATCH:<batchId>
    if (trimmed.toUpperCase().startsWith(qrPrefix)) {
      final idPart = trimmed.substring(qrPrefix.length).trim();
      if (idPart.isNotEmpty) {
        return (batchId: idPart, batchCode: null);
      }
    }

    // 2. Dukungan opsional JSON ringkas: {"batchId":"...","batchCode":"..."}
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          final id = (decoded['batchId'] ?? decoded['id'])?.toString().trim();
          final code =
              (decoded['batchCode'] ?? decoded['code'])?.toString().trim();
          if ((id != null && id.isNotEmpty) ||
              (code != null && code.isNotEmpty)) {
            return (batchId: id, batchCode: code?.toUpperCase());
          }
        }
      } catch (_) {}
    }

    // 3. Input manual berupa kode batch SLB-YYYYMMDD-XXXX
    final upper = trimmed.toUpperCase();
    if (upper.startsWith('SLB-')) {
      return (batchId: null, batchCode: upper);
    }

    // 4. Fallback: coba anggap sebagai docId maupun batchCode
    return (batchId: trimmed, batchCode: upper);
  }

  Stream<List<StockBatch>> streamDaftarBatch({int limit = 30}) {
    return _batchesRef
        .orderBy('tanggalTimbang', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs.map(StockBatch.fromFirestore).toList(),
        );
  }

  Future<StockBatch> buatBatchBaru({
    String? supplyId,
    String? petaniUid,
    required String namaPetani,
    required String kotaAsal,
    required String kategoriId,
    required String namaKategori,
    required double beratKg,
    required String catatanQc,
  }) async {
    final docRef = _batchesRef.doc();
    final now = DateTime.now();
    final batchCode = generateBatchCode(now);

    final batch = StockBatch(
      id: docRef.id,
      batchCode: batchCode,
      supplyId: (supplyId != null && supplyId.trim().isNotEmpty)
          ? supplyId.trim()
          : null,
      petaniUid: (petaniUid != null && petaniUid.trim().isNotEmpty)
          ? petaniUid.trim()
          : null,
      namaPetani: namaPetani.trim(),
      kotaAsal:
          kotaAsal.trim().isEmpty ? 'Bandung Barat' : kotaAsal.trim(),
      kategoriId: kategoriId.trim(),
      namaKategori: namaKategori.trim(),
      beratKg: beratKg,
      catatanQc: catatanQc.trim().isEmpty
          ? 'Aktif, capit lengkap, Grade A'
          : catatanQc.trim(),
      status: StockBatch.statusLabelDicetak,
      tanggalTimbang: now,
    );

    await docRef.set(batch.toFirestoreCreateMap());
    return batch;
  }

  Future<StockBatch?> cariBatchDariInput(String rawInput) async {
    final parsed = parseQrInput(rawInput);

    if (parsed.batchId != null && parsed.batchId!.isNotEmpty) {
      final doc = await _batchesRef.doc(parsed.batchId).get();
      if (doc.exists) {
        return StockBatch.fromFirestore(doc);
      }
    }

    if (parsed.batchCode != null && parsed.batchCode!.isNotEmpty) {
      final q = await _batchesRef
          .where('batchCode', isEqualTo: parsed.batchCode)
          .limit(1)
          .get();
      if (q.docs.isNotEmpty) {
        return StockBatch.fromFirestore(q.docs.first);
      }
    }

    return null;
  }

  /// Transaksi atomik anti double-restock:
  /// 1. Memverifikasi status batch masih 'Label Dicetak'
  /// 2. Mengubah status batch -> 'Masuk Stok' + mencatat restockedAt & restockedBy
  /// 3. Menambah stok pada `categories/{kategoriId}` sebesar `beratKg`
  /// 4. Mengirim notifikasi real-time ke Restoran
  Future<RestockResult> restockBatchAtomik({
    required String batchId,
    required String adminNama,
  }) async {
    try {
      StockBatch? hasilBatch;
      double? stokBaru;

      await _db.runTransaction((tx) async {
        final batchRef = _batchesRef.doc(batchId);
        final batchSnap = await tx.get(batchRef);
        if (!batchSnap.exists) {
          throw StateError('Batch tidak ditemukan di database.');
        }

        final batch = StockBatch.fromFirestore(batchSnap);
        if (batch.status != StockBatch.statusLabelDicetak) {
          throw StateError(
            'Batch ${batch.batchCode} sudah berstatus "${batch.status}" dan tidak dapat di-restock ulang (Anti Double-Restock).',
          );
        }

        if (batch.beratKg <= 0) {
          throw StateError('Berat batch tidak valid (${batch.beratKg} kg).');
        }

        final data = DataSaungLobster.instance;
        final resolvedKategoriId = batch.kategoriId.isNotEmpty
            ? batch.kategoriId
            : (data.kategoriDocIds[batch.namaKategori] ??
                batch.namaKategori
                    .toLowerCase()
                    .replaceAll(RegExp(r'[^a-z0-9]+'), '_'));

        final catRef = _db.collection('categories').doc(resolvedKategoriId);
        final catSnap = await tx.get(catRef);
        if (!catSnap.exists) {
          throw StateError(
            'Kategori "${batch.namaKategori}" ($resolvedKategoriId) tidak ditemukan di katalog gudang.',
          );
        }

        final catData = catSnap.data() ?? const <String, dynamic>{};
        final stokLama = (catData['stok'] as num?)?.toDouble() ?? 0.0;
        final totalStokBaru = double.parse(
          (stokLama + batch.beratKg).toStringAsFixed(2),
        );
        stokBaru = totalStokBaru;

        tx.update(catRef, {
          'stok': totalStokBaru,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        tx.update(batchRef, {
          'status': StockBatch.statusMasukStok,
          'restockedAt': FieldValue.serverTimestamp(),
          'restockedBy': adminNama,
        });

        hasilBatch = batch.copyWith(
          status: StockBatch.statusMasukStok,
          restockedAt: DateTime.now(),
          restockedBy: adminNama,
        );
      });

      final batchFinal = hasilBatch;
      if (batchFinal != null) {
        NotificationService.instance.kirimNotifikasi(
          targetRole: 'Restoran',
          judul: 'Stok Lobster Segar Baru Masuk!',
          pesan:
              '${batchFinal.beratKg.toStringAsFixed(1)} kg ${batchFinal.namaKategori} (${batchFinal.catatanQc}) baru saja masuk gudang & siap dipesan.',
          tipe: 'stok',
        );
      }

      return RestockResult(
        success: true,
        message:
            'Batch ${batchFinal?.batchCode ?? ''} (+${batchFinal?.beratKg.toStringAsFixed(1) ?? '0'} kg ${batchFinal?.namaKategori ?? ''}) berhasil masuk ke stok gudang.',
        updatedBatch: batchFinal,
        stokBaruKategori: stokBaru,
      );
    } on StateError catch (e) {
      return RestockResult(success: false, message: e.message);
    } catch (e) {
      return RestockResult(
        success: false,
        message: 'Gagal memproses restock batch: $e',
      );
    }
  }

  /// Generate & cetak/simpan label QR Code format struk thermal 58mm (PDF Vector).
  Future<void> cetakLabelQrPdf58mm(StockBatch batch) async {
    final doc = pw.Document(
      title: 'Label QR ${batch.batchCode}',
      author: 'SaungLobster Pos Timbang',
    );

    pw.MemoryImage? logo;
    try {
      final bytes = await rootBundle.load(
        'assets/images/logo_saung_lobster.jpeg',
      );
      logo = pw.MemoryImage(bytes.buffer.asUint8List());
    } catch (_) {
      logo = null;
    }

    const crimson = PdfColor.fromInt(0xFFE63946);
    const crimsonDark = PdfColor.fromInt(0xFF9E1B24);
    const ink = PdfColor.fromInt(0xFF1A1113);
    const muted = PdfColor.fromInt(0xFF5A4549);

    final format58mm = PdfPageFormat(
      58 * PdfPageFormat.mm,
      102 * PdfPageFormat.mm,
      marginAll: 3.2 * PdfPageFormat.mm,
    );

    final waktuStr = DateFormat('dd/MM/yyyy HH:mm').format(batch.tanggalTimbang);

    doc.addPage(
      pw.Page(
        pageFormat: format58mm,
        build: (context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(5),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: ink, width: 0.9),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                // Header Brand + Logo
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  children: [
                    if (logo != null) ...[
                      pw.Container(
                        width: 22,
                        height: 22,
                        decoration: pw.BoxDecoration(
                          shape: pw.BoxShape.circle,
                          border: pw.Border.all(color: crimson, width: 0.8),
                        ),
                        child: pw.ClipOval(
                          child: pw.Image(logo, fit: pw.BoxFit.cover),
                        ),
                      ),
                      pw.SizedBox(width: 5),
                    ],
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'SAUNG LOBSTER',
                          style: pw.TextStyle(
                            fontSize: 9.5,
                            fontWeight: pw.FontWeight.bold,
                            color: crimsonDark,
                            letterSpacing: 0.8,
                          ),
                        ),
                        pw.Text(
                          'POS TIMBANG & TRACEABILITY',
                          style: const pw.TextStyle(
                            fontSize: 5.5,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                pw.Divider(height: 6, thickness: 0.6, color: muted),

                // QR Vector (tajam di printer thermal 58mm & layar HP)
                pw.Container(
                  padding: const pw.EdgeInsets.all(4),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    border: pw.Border.all(color: ink, width: 0.6),
                    borderRadius: pw.BorderRadius.circular(3),
                  ),
                  child: pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(
                      errorCorrectLevel: pw.BarcodeQRCorrectionLevel.medium,
                    ),
                    data: batch.qrPayload,
                    width: 92,
                    height: 92,
                    drawText: false,
                  ),
                ),
                pw.SizedBox(height: 3),

                // Kode Batch
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: pw.BoxDecoration(
                    color: crimsonDark,
                    borderRadius: pw.BorderRadius.circular(3),
                  ),
                  child: pw.Text(
                    batch.batchCode,
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                pw.SizedBox(height: 4),

                // Berat & Kategori Highlight
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 4,
                  ),
                  decoration: pw.BoxDecoration(
                    color: const PdfColor.fromInt(0xFFF9ECEE),
                    borderRadius: pw.BorderRadius.circular(3),
                    border: pw.Border.all(color: crimson, width: 0.5),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        '${batch.beratKg.toStringAsFixed(1)} KG',
                        style: pw.TextStyle(
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                          color: ink,
                        ),
                      ),
                      pw.Text(
                        batch.namaKategori,
                        textAlign: pw.TextAlign.center,
                        maxLines: 2,
                        style: pw.TextStyle(
                          fontSize: 7.5,
                          fontWeight: pw.FontWeight.bold,
                          color: crimsonDark,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 4),

                // Metadata Asal-Usul
                _barisLabelPdf('Petani', batch.namaPetani),
                _barisLabelPdf('Asal', batch.kotaAsal),
                _barisLabelPdf('Timbang', waktuStr),
                _barisLabelPdf('QC', batch.catatanQc),

                pw.Divider(height: 6, thickness: 0.5, color: muted),
                pw.Text(
                  'Scan QR untuk Restock / Cek Asal-Usul',
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 5.5, color: muted),
                ),
              ],
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(
      name: 'Label_QR_${batch.batchCode}.pdf',
      onLayout: (_) async => doc.save(),
    );
  }

  pw.Widget _barisLabelPdf(String label, String nilai) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 1.5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 34,
            child: pw.Text(
              '$label:',
              style: pw.TextStyle(
                fontSize: 6.2,
                fontWeight: pw.FontWeight.bold,
                color: const PdfColor.fromInt(0xFF5A4549),
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              nilai,
              maxLines: 2,
              style: const pw.TextStyle(
                fontSize: 6.2,
                color: PdfColor.fromInt(0xFF1A1113),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
