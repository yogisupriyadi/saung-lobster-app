import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:saunglobster/models/pasokan.dart';
import 'package:saunglobster/models/pesanan_restoran.dart';
import 'package:saunglobster/state/data_saung_lobster.dart';

class PdfReportService {
  PdfReportService._();

  static final PdfReportService instance = PdfReportService._();

  static const _crimson = PdfColor.fromInt(0xFFE63946);
  static const _crimsonDark = PdfColor.fromInt(0xFF9E1B24);
  static const _green = PdfColor.fromInt(0xFF22B573);
  static const _softBg = PdfColor.fromInt(0xFFFFF5F6);
  static const _textMain = PdfColor.fromInt(0xFF1F1215);
  static const _textMuted = PdfColor.fromInt(0xFF6B4F55);

  Future<pw.MemoryImage?> _muatLogo() async {
    try {
      final data = await rootBundle.load('assets/images/logo_saung_lobster.jpeg');
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  pw.Widget _headerPdf({
    required pw.MemoryImage? logo,
    required String jenisDokumen,
    required String nomorDokumen,
    required String subInfo,
  }) {
    final gudang = DataSaungLobster.instance.gudangAlamat;
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: _softBg,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: _crimson, width: 1.2),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (logo != null) ...[
            pw.Container(
              width: 54,
              height: 54,
              padding: const pw.EdgeInsets.all(3),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                shape: pw.BoxShape.circle,
                border: pw.Border.all(color: _crimson, width: 1),
              ),
              child: pw.ClipOval(
                child: pw.Image(logo, fit: pw.BoxFit.contain),
              ),
            ),
            pw.SizedBox(width: 14),
          ],
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'SAUNG LOBSTER',
                  style: pw.TextStyle(
                    fontSize: 17,
                    fontWeight: pw.FontWeight.bold,
                    color: _crimsonDark,
                    letterSpacing: 1.5,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Freshwater Lobster Supplier • EST 2021',
                  style: const pw.TextStyle(fontSize: 9, color: _textMuted),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  gudang,
                  style: const pw.TextStyle(fontSize: 8.5, color: _textMuted),
                ),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: pw.BoxDecoration(
                  color: _crimson,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  jenisDokumen,
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9.5,
                  ),
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Text(
                nomorDokumen,
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: _textMain,
                ),
              ),
              pw.Text(
                subInfo,
                style: const pw.TextStyle(fontSize: 8.5, color: _textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _barisMeta(String label, String nilai, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 9.5, color: _textMuted),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: pw.Text(
              nilai,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                color: _textMain,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 1. INVOICE / NOTA RESMI PESANAN PDF (Restoran & Admin — TANPA HPP / harga beli)
  Future<void> cetakInvoicePesananPdf(PesananRestoran order) async {
    final logo = await _muatLogo();
    final pdf = pw.Document();
    final rupiah = DataSaungLobster.formatRupiah;
    final cetakAt = DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now());
    final tempoStr = order.jatuhTempo != null
        ? DateFormat('dd MMM yyyy').format(order.jatuhTempo!)
        : '-';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _headerPdf(
              logo: logo,
              jenisDokumen: 'INVOICE RESMI',
              nomorDokumen: '#ORD-${order.id}',
              subInfo: 'Tanggal: ${order.tanggal}',
            ),
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: PdfColors.grey300),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'INFORMASI PELANGGAN & PENGIRIMAN',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: _crimsonDark,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  _barisMeta('Nama Restoran / Usaha', order.namaRestoran, bold: true),
                  _barisMeta('Nomor WhatsApp', order.noHp),
                  _barisMeta('Alamat Pengiriman', order.alamat),
                  _barisMeta('Metode Pembayaran', order.metodePembayaran),
                  _barisMeta(
                    'Status Pembayaran',
                    order.isLunas ? 'LUNAS' : 'BELUM LUNAS / TEMPO',
                    bold: true,
                  ),
                  if (!order.isLunas && order.jatuhTempo != null)
                    _barisMeta('Jatuh Tempo Tagihan', tempoStr, bold: true),
                  _barisMeta('Status Pengiriman', order.statusKirim.toUpperCase()),
                  if (order.statusKlaimDoa != 'Tidak Ada')
                    _barisMeta(
                      'Status Garansi Hidup (DoA)',
                      '${order.statusKlaimDoa} (${(order.beratMatiKg ?? 0).toStringAsFixed(1)} kg)',
                    ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 9.5,
              ),
              headerDecoration: const pw.BoxDecoration(color: _crimsonDark),
              cellStyle: const pw.TextStyle(fontSize: 9.5, color: _textMain),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 7,
              ),
              headers: [
                'Produk',
                'Kondisi',
                'Berat',
                'Harga / kg',
                'Subtotal',
              ],
              data: [
                [
                  order.kategori,
                  order.kondisiOrder,
                  '${order.beratKg.toStringAsFixed(1)} kg',
                  rupiah(order.hargaJualPerKg),
                  rupiah(order.subtotalProduk),
                ],
                [
                  'Kemasan: ${order.jenisKemasan}',
                  order.garansiHidup ? 'Garansi 100% Hidup' : 'Standar Dingin',
                  '1 paket',
                  order.biayaKemasan <= 0
                      ? 'GRATIS'
                      : rupiah(order.biayaKemasan),
                  order.biayaKemasan <= 0
                      ? 'GRATIS'
                      : rupiah(order.biayaKemasan),
                ],
              ],
            ),
            pw.SizedBox(height: 14),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Container(
                width: 240,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: _softBg,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: _crimson),
                ),
                child: pw.Column(
                  children: [
                    _barisMeta('Subtotal Produk', rupiah(order.subtotalProduk)),
                    _barisMeta(
                      'Biaya Kemasan',
                      order.biayaKemasan <= 0
                          ? 'GRATIS'
                          : rupiah(order.biayaKemasan),
                    ),
                    pw.Divider(color: _crimson),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'TOTAL TAGIHAN',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 11,
                            color: _crimsonDark,
                          ),
                        ),
                        pw.Text(
                          rupiah(order.totalHarga),
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 12,
                            color: _crimsonDark,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (order.catatan != null && order.catatan!.trim().isNotEmpty) ...[
              pw.SizedBox(height: 14),
              pw.Text(
                'Catatan: ${order.catatan}',
                style: const pw.TextStyle(fontSize: 9, color: _textMuted),
              ),
            ],
            pw.Spacer(),
            pw.Divider(color: PdfColors.grey300),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Dokumen resmi diterbitkan otomatis oleh sistem SaungLobster.',
                  style: const pw.TextStyle(fontSize: 8, color: _textMuted),
                ),
                pw.Text(
                  'Dicetak: $cetakAt',
                  style: const pw.TextStyle(fontSize: 8, color: _textMuted),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(
      name: 'Invoice_SaungLobster_ORD_${order.id}.pdf',
      onLayout: (_) async => pdf.save(),
    );
  }

  /// 2. BUKTI SETOR PANEN PDF (Petani & Admin — TANPA harga jual restoran)
  Future<void> cetakBuktiSetorPanenPdf(Pasokan pasokan) async {
    final logo = await _muatLogo();
    final pdf = pw.Document();
    final rupiah = DataSaungLobster.formatRupiah;
    final cetakAt = DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now());
    final infoWadah = pasokan.siapkanWadah
        ? (pasokan.jenisWadah ?? 'Disiapkan Mitra')
        : 'Dibawa Kurir Gudang';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _headerPdf(
              logo: logo,
              jenisDokumen: 'BUKTI SETOR PANEN',
              nomorDokumen: '#PSK-${pasokan.id}',
              subInfo: 'Tanggal: ${pasokan.tanggal}',
            ),
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: PdfColors.grey300),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'INFORMASI MITRA PANEN & PENCAIRAN',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: _crimsonDark,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  _barisMeta('Nama Mitra Panen', pasokan.namaPetani, bold: true),
                  _barisMeta('Lokasi Kolam / Penjemputan', pasokan.lokasiPetani),
                  if (pasokan.sessionJudul != null &&
                      pasokan.sessionJudul!.isNotEmpty)
                    _barisMeta('Sesi Penerimaan', pasokan.sessionJudul!),
                  _barisMeta('Status Verifikasi', pasokan.status.toUpperCase(),
                      bold: true),
                  _barisMeta('Metode Pencairan', pasokan.metodePencairan),
                  _barisMeta('Rekening / Tujuan', pasokan.rekeningTujuan ?? '-'),
                  _barisMeta(
                    'Status Dana',
                    pasokan.status != 'Diterima'
                        ? '-'
                        : (pasokan.danaDicairkan
                            ? 'SUDAH DICAIRKAN'
                            : 'MENUNGGU PENCAIRAN'),
                    bold: true,
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 9.5,
              ),
              headerDecoration: const pw.BoxDecoration(color: _green),
              cellStyle: const pw.TextStyle(fontSize: 9.5, color: _textMain),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 7,
              ),
              headers: [
                'Ukuran',
                'Kondisi',
                'Wadah',
                'Estimasi',
                'Diterima',
                'Harga Beli/kg',
              ],
              data: [
                [
                  pasokan.kategori,
                  pasokan.kondisi,
                  infoWadah,
                  '${pasokan.jumlah.toStringAsFixed(1)} kg',
                  pasokan.status == 'Diterima'
                      ? '${pasokan.beratDiterima.toStringAsFixed(1)} kg'
                      : '-',
                  pasokan.status == 'Diterima'
                      ? rupiah(pasokan.hargaBeliSaatTerima)
                      : 'Menunggu ACC',
                ],
              ],
            ),
            pw.SizedBox(height: 14),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Container(
                width: 240,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: _softBg,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: _green),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'TOTAL PEMBAYARAN',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10.5,
                        color: _textMain,
                      ),
                    ),
                    pw.Text(
                      rupiah(pasokan.totalBayar),
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 12,
                        color: _green,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (pasokan.catatan != null &&
                pasokan.catatan!.trim().isNotEmpty) ...[
              pw.SizedBox(height: 14),
              pw.Text(
                'Catatan: ${pasokan.catatan}',
                style: const pw.TextStyle(fontSize: 9, color: _textMuted),
              ),
            ],
            pw.Spacer(),
            pw.Divider(color: PdfColors.grey300),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Bukti setor resmi SaungLobster • Terima kasih atas kemitraan Anda.',
                  style: const pw.TextStyle(fontSize: 8, color: _textMuted),
                ),
                pw.Text(
                  'Dicetak: $cetakAt',
                  style: const pw.TextStyle(fontSize: 8, color: _textMuted),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(
      name: 'Bukti_Setor_SaungLobster_PSK_${pasokan.id}.pdf',
      onLayout: (_) async => pdf.save(),
    );
  }

  /// 3. REKAP LAPORAN LABA HPP PDF (KHUSUS ADMIN — mengikuti filter tanggal aktif)
  Future<void> cetakRekapLabaAdminPdf({
    required String labelPeriode,
    required List<PesananRestoran> orders,
    required List<Pasokan> supplies,
  }) async {
    final logo = await _muatLogo();
    final pdf = pw.Document();
    final rupiah = DataSaungLobster.formatRupiah;
    final cetakAt = DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now());

    final double omzet = orders.fold(0, (a, o) => a + o.totalHarga);
    final double modalHpp = orders.fold(0, (a, o) => a + o.modalProduk);
    final double labaKotor = orders.fold(0, (a, o) => a + o.labaOrder);
    final double labaLunas =
        orders.where((o) => o.isLunas).fold(0, (a, o) => a + o.labaOrder);
    final double potensiTempo =
        orders.where((o) => !o.isLunas).fold(0, (a, o) => a + o.labaOrder);
    final double piutangTempo =
        orders.where((o) => !o.isLunas).fold(0, (a, o) => a + o.totalHarga);

    final diterimaSupplies =
        supplies.where((p) => p.status == 'Diterima').toList();
    final double volumePanenKg =
        diterimaSupplies.fold(0, (a, p) => a + p.beratDiterima);
    final double kewajibanPetani = diterimaSupplies
        .where((p) => !p.danaDicairkan)
        .fold(0, (a, p) => a + p.totalBayar);

    pw.Widget kartuKpi(String judul, String nilai, PdfColor aksen) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            borderRadius: pw.BorderRadius.circular(8),
            border: pw.Border.all(color: aksen, width: 0.9),
            color: PdfColors.white,
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                judul,
                style: const pw.TextStyle(fontSize: 8.5, color: _textMuted),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                nilai,
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: aksen,
                ),
              ),
            ],
          ),
        ),
      );
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(26),
        footer: (context) => pw.Column(
          children: [
            pw.Divider(color: PdfColors.grey300),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Laporan Internal Admin SaungLobster • Periode: $labelPeriode',
                  style: const pw.TextStyle(fontSize: 8, color: _textMuted),
                ),
                pw.Text(
                  'Halaman ${context.pageNumber} / ${context.pagesCount}',
                  style: const pw.TextStyle(fontSize: 8, color: _textMuted),
                ),
              ],
            ),
          ],
        ),
        build: (context) => [
          _headerPdf(
            logo: logo,
            jenisDokumen: 'LAPORAN LABA HPP',
            nomorDokumen: 'Periode: $labelPeriode',
            subInfo: 'Dicetak: $cetakAt',
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              kartuKpi('Total Omzet', rupiah(omzet), _crimsonDark),
              pw.SizedBox(width: 8),
              kartuKpi('Total Modal HPP', rupiah(modalHpp), _textMain),
              pw.SizedBox(width: 8),
              kartuKpi('Laba Kotor HPP', rupiah(labaKotor), _green),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              kartuKpi('Laba Terealisasi', rupiah(labaLunas), _green),
              pw.SizedBox(width: 8),
              kartuKpi('Potensi Laba Tempo', rupiah(potensiTempo), _crimson),
              pw.SizedBox(width: 8),
              kartuKpi('Piutang Tempo', rupiah(piutangTempo), _crimsonDark),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              kartuKpi(
                'Volume Panen Masuk',
                '${volumePanenKg.toStringAsFixed(1)} kg (${diterimaSupplies.length} setor)',
                _green,
              ),
              pw.SizedBox(width: 8),
              kartuKpi(
                'Kewajiban Cair Petani',
                rupiah(kewajibanPetani),
                _crimsonDark,
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'RINCIAN TRANSAKSI PENJUALAN (${orders.length} Order)',
            style: pw.TextStyle(
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
              color: _crimsonDark,
            ),
          ),
          pw.SizedBox(height: 6),
          if (orders.isEmpty)
            pw.Text(
              'Tidak ada transaksi penjualan pada periode "$labelPeriode".',
              style: const pw.TextStyle(fontSize: 9, color: _textMuted),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 8.5,
              ),
              headerDecoration: const pw.BoxDecoration(color: _crimsonDark),
              cellStyle: const pw.TextStyle(fontSize: 8.2, color: _textMain),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 5,
                vertical: 5,
              ),
              headers: [
                'Order',
                'Tanggal',
                'Restoran',
                'Produk',
                'Omzet',
                'HPP',
                'Laba',
                'Bayar',
              ],
              data: orders.map((o) {
                return [
                  '#ORD-${o.id}',
                  o.tanggal,
                  o.namaRestoran,
                  '${o.kategori} (${o.beratKg.toStringAsFixed(1)}kg)',
                  rupiah(o.totalHarga),
                  rupiah(o.modalProduk),
                  rupiah(o.labaOrder),
                  o.isLunas ? 'Lunas' : 'Tempo',
                ];
              }).toList(),
            ),
          pw.SizedBox(height: 16),
          pw.Text(
            'RINCIAN PASOKAN PANEN DITERIMA (${diterimaSupplies.length} Setoran)',
            style: pw.TextStyle(
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
              color: _green,
            ),
          ),
          pw.SizedBox(height: 6),
          if (diterimaSupplies.isEmpty)
            pw.Text(
              'Tidak ada pasokan panen diterima pada periode "$labelPeriode".',
              style: const pw.TextStyle(fontSize: 9, color: _textMuted),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 8.5,
              ),
              headerDecoration: const pw.BoxDecoration(color: _green),
              cellStyle: const pw.TextStyle(fontSize: 8.2, color: _textMain),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 5,
                vertical: 5,
              ),
              headers: [
                'Setoran',
                'Tanggal',
                'Mitra Petani',
                'Ukuran',
                'Diterima',
                'Total Beli',
                'Dana',
              ],
              data: diterimaSupplies.map((p) {
                return [
                  '#PSK-${p.id}',
                  p.tanggal,
                  p.namaPetani,
                  p.kategori,
                  '${p.beratDiterima.toStringAsFixed(1)} kg',
                  rupiah(p.totalBayar),
                  p.danaDicairkan ? 'Cair' : 'Menunggu',
                ];
              }).toList(),
            ),
        ],
      ),
    );

    await Printing.layoutPdf(
      name: 'Rekap_Laba_HPP_SaungLobster_${labelPeriode.replaceAll(' ', '_')}.pdf',
      onLayout: (_) async => pdf.save(),
    );
  }
}
