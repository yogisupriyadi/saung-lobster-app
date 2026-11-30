import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:saunglobster/models/pasokan.dart';
import 'package:saunglobster/models/stock_batch.dart';
import 'package:saunglobster/screens/scan_qr_restock_page.dart';
import 'package:saunglobster/services/batch_qr_service.dart';
import 'package:saunglobster/state/data_saung_lobster.dart';
import 'package:saunglobster/widgets/komponen_ui.dart';

class PosTimbangPage extends StatefulWidget {
  const PosTimbangPage({super.key});

  @override
  State<PosTimbangPage> createState() => _PosTimbangPageState();
}

class _PosTimbangPageState extends State<PosTimbangPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  bool _modeDariSetoran = true;
  Pasokan? _pasokanDipilih;

  final _namaPetaniCtrl = TextEditingController();
  final _kotaAsalCtrl = TextEditingController(text: 'Bandung Barat');
  final _beratCtrl = TextEditingController();
  final _catatanQcCtrl = TextEditingController(
    text: 'Aktif, capit lengkap, Grade A',
  );
  String? _kategoriDipilih;
  bool _sedangBuat = false;

  StockBatch? _batchTerakhir;
  String _filterRiwayat = 'Semua';

  static const List<String> _presetQc = [
    'Aktif, capit lengkap, Grade A',
    'Segar, ukuran seragam, Grade A',
    'Grade B, capit 1 lepas',
    'Sortir khusus restoran premium',
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    final data = DataSaungLobster.instance;
    if (data.daftarKategori.isNotEmpty) {
      _kategoriDipilih = data.daftarKategori.first;
    }
    if (data.pasokan.isEmpty) {
      _modeDariSetoran = false;
    }
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _namaPetaniCtrl.dispose();
    _kotaAsalCtrl.dispose();
    _beratCtrl.dispose();
    _catatanQcCtrl.dispose();
    super.dispose();
  }

  void _terapkanDariPasokan(Pasokan? p) {
    setState(() {
      _pasokanDipilih = p;
      if (p != null) {
        _namaPetaniCtrl.text = p.namaPetani;
        _kotaAsalCtrl.text = p.lokasiPetani.isNotEmpty
            ? p.lokasiPetani
            : 'Bandung Barat';
        final beratRef = p.beratDiterima > 0 ? p.beratDiterima : p.jumlah;
        _beratCtrl.text = beratRef.toStringAsFixed(1);

        final daftarKat = DataSaungLobster.instance.daftarKategori;
        if (daftarKat.contains(p.kategori)) {
          _kategoriDipilih = p.kategori;
        }
        if (p.kondisi.isNotEmpty) {
          _catatanQcCtrl.text = '${p.kondisi}, capit lengkap, Grade A';
        }
      }
    });
  }

  Future<void> _buatBatchDanLabel() async {
    final data = DataSaungLobster.instance;
    final namaPetani = _namaPetaniCtrl.text.trim();
    final kotaAsal = _kotaAsalCtrl.text.trim();
    final berat =
        double.tryParse(_beratCtrl.text.trim().replaceAll(',', '.')) ?? 0;
    final kategori = _kategoriDipilih;
    final catatanQc = _catatanQcCtrl.text.trim();

    if (namaPetani.isEmpty) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Sumber Petani Kosong',
        message: 'Pilih setoran petani atau isi nama petani/sumber terlebih dahulu.',
      );
      return;
    }
    if (kategori == null || kategori.isEmpty) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Kategori Belum Dipilih',
        message: 'Pilih ukuran/kategori lobster yang ditimbang.',
      );
      return;
    }
    if (berat <= 0) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Berat Tidak Valid',
        message: 'Masukkan berat hasil timbang aktual (kg) lebih dari 0.',
      );
      return;
    }

    setState(() => _sedangBuat = true);
    try {
      final kategoriId = data.kategoriDocIds[kategori] ??
          kategori.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

      final batch = await BatchQrService.instance.buatBatchBaru(
        supplyId: _modeDariSetoran ? _pasokanDipilih?.docId : null,
        petaniUid: _modeDariSetoran ? _pasokanDipilih?.petaniUid : null,
        namaPetani: namaPetani,
        kotaAsal: kotaAsal,
        kategoriId: kategoriId,
        namaKategori: kategori,
        beratKg: berat,
        catatanQc: catatanQc,
      );

      if (!mounted) return;
      setState(() {
        _batchTerakhir = batch;
        _sedangBuat = false;
      });

      await GlassFeedbackDialog.show(
        context,
        isSuccess: true,
        title: 'Label QR Berhasil Dibuat',
        message:
            'Batch ${batch.batchCode} (${batch.beratKg.toStringAsFixed(1)} kg ${batch.namaKategori}) siap dicetak atau di-scan masuk stok.',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sedangBuat = false);
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Gagal Membuat Batch',
        message: 'Terjadi kendala saat menyimpan ke Firestore: $e',
      );
    }
  }

  Future<void> _cetakPdfLabel(StockBatch batch) async {
    try {
      await BatchQrService.instance.cetakLabelQrPdf58mm(batch);
    } catch (e) {
      if (!mounted) return;
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Gagal Membuat PDF Label',
        message: 'Tidak dapat membuat dokumen PDF 58mm saat ini. ($e)',
      );
    }
  }

  void _bukaScanner({String? initialLookup}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScanQrRestockPage(initialLookupInput: initialLookup),
      ),
    );
  }

  void _bukaSheetDetailBatch(StockBatch batch) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: warnaModalSheet(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        final teksSekunder = warnaTeksSekunder(sheetCtx);
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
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
                  const SizedBox(height: 14),
                  _KartuPreviewLabelQr(
                    batch: batch,
                    onCetakPdf: () => _cetakPdfLabel(batch),
                    onScanMasukStok: () {
                      Navigator.pop(sheetCtx);
                      _bukaScanner();
                    },
                    onProsesLangsung: batch.bisaDirestock
                        ? () {
                            Navigator.pop(sheetCtx);
                            _bukaScanner(initialLookup: batch.qrPayload);
                          }
                        : null,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = DataSaungLobster.instance.akunAktif?.peran == 'Admin';
    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pos Timbang & QR')),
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
                      'Akses Khusus Admin',
                      style: TextStyle(
                        color: warnaTeksUtama(context),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Halaman Pos Timbang & Label QR hanya tersedia untuk Admin SaungLobster.',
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

    final topPad = MediaQuery.of(context).padding.top + kToolbarHeight;
    final dark = isTemaGelap(context);
    final teksUtama = warnaTeksUtama(context);
    final teksSekunder = warnaTeksSekunder(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Pos Timbang & Label QR',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Tooltip(
              message: 'Buka Scanner QR Restock',
              child: GestureDetector(
                onTap: () => _bukaScanner(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: merah.withValues(alpha: dark ? 0.28 : 0.14),
                    border: Border.all(
                      color: merah.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.qr_code_scanner_rounded,
                        size: 16,
                        color: dark ? Colors.white : merah,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Scan QR',
                        style: TextStyle(
                          color: dark ? Colors.white : merah,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: LiquidBackground(
        child: Stack(
          children: [
            Column(
              children: [
                SizedBox(height: topPad + 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GlassCard(
                    padding: const EdgeInsets.all(4),
                    borderRadius: 20,
                    child: TabBar(
                      controller: _tabCtrl,
                      dividerColor: Colors.transparent,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(
                          colors: [merah, merahTua],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: merah.withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: teksSekunder,
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                      ),
                      tabs: const [
                        Tab(
                          height: 40,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.scale_rounded, size: 16),
                              SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Timbang & Label',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Tab(
                          height: 40,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.history_rounded, size: 16),
                              SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Daftar Batch',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: TabBarView(
                    controller: _tabCtrl,
                    children: [
                      _buildTabTimbang(teksUtama, teksSekunder),
                      _buildTabRiwayatBatch(teksUtama, teksSekunder),
                    ],
                  ),
                ),
              ],
            ),
            TopHeaderFade(height: topPad),
          ],
        ),
      ),
    );
  }

  Widget _buildTabTimbang(Color teksUtama, Color teksSekunder) {
    return AnimatedBuilder(
      animation: DataSaungLobster.instance,
      builder: (context, _) {
        final data = DataSaungLobster.instance;
        final daftarKat = data.daftarKategori;
        if (_kategoriDipilih == null && daftarKat.isNotEmpty) {
          _kategoriDipilih = daftarKat.first;
        }
        final pasokanTersedia = data.pasokan
            .where((p) => p.status != 'Ditolak')
            .toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
          children: [
            // Preview Label QR Terakhir (jika baru saja dibuat)
            if (_batchTerakhir != null) ...[
              _KartuPreviewLabelQr(
                batch: _batchTerakhir!,
                onCetakPdf: () => _cetakPdfLabel(_batchTerakhir!),
                onScanMasukStok: () => _bukaScanner(),
                onProsesLangsung: _batchTerakhir!.bisaDirestock
                    ? () => _bukaScanner(
                          initialLookup: _batchTerakhir!.qrPayload,
                        )
                    : null,
              ),
              const SizedBox(height: 16),
            ],

            GlassCard(
              padding: const EdgeInsets.all(18),
              borderRadius: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                          Icons.qr_code_2_rounded,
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
                              'Input Hasil Timbang Gudang',
                              style: TextStyle(
                                color: teksUtama,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Buat batch QR traceability sebelum lobster masuk kolam stok.',
                              style: TextStyle(
                                color: teksSekunder,
                                fontSize: 11.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Toggle sumber data
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('Dari Setoran Petani'),
                        selected: _modeDariSetoran,
                        onSelected: (v) {
                          setState(() {
                            _modeDariSetoran = true;
                          });
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Input Manual / Langsung'),
                        selected: !_modeDariSetoran,
                        onSelected: (v) {
                          setState(() {
                            _modeDariSetoran = false;
                            _pasokanDipilih = null;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  if (_modeDariSetoran) ...[
                    if (pasokanTersedia.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: emas.withValues(alpha: 0.12),
                          border: Border.all(
                            color: emas.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          'Belum ada data setoran petani yang masuk. Anda bisa beralih ke mode Input Manual.',
                          style: TextStyle(color: teksSekunder, fontSize: 12),
                        ),
                      )
                    else ...[
                      DropdownButtonFormField<Pasokan>(
                        initialValue: pasokanTersedia.contains(_pasokanDipilih)
                            ? _pasokanDipilih
                            : null,
                        isExpanded: true,
                        dropdownColor: warnaModalSheet(context),
                        decoration: glassInputDecoration(
                          context,
                          label: 'Pilih Setoran Petani',
                          icon: Icons.agriculture_rounded,
                        ),
                        hint: Text(
                          'Pilih setoran masuk untuk isi otomatis...',
                          style: TextStyle(color: teksSekunder, fontSize: 13),
                        ),
                        items: pasokanTersedia.map((p) {
                          return DropdownMenuItem<Pasokan>(
                            value: p,
                            child: Text(
                              '#PSK-${p.id} • ${p.namaPetani} (${p.kategori}, ${p.jumlah} kg)',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: teksUtama, fontSize: 13),
                            ),
                          );
                        }).toList(),
                        onChanged: _sedangBuat ? null : _terapkanDariPasokan,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],

                  TextField(
                    controller: _namaPetaniCtrl,
                    enabled: !_sedangBuat,
                    style: TextStyle(color: teksUtama),
                    decoration: glassInputDecoration(
                      context,
                      label: 'Nama Petani / Sumber Kolam',
                      hint: 'Misal: Kolam Pak Rahmat Cianjur',
                      icon: Icons.person_outline_rounded,
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: _kotaAsalCtrl,
                    enabled: !_sedangBuat,
                    style: TextStyle(color: teksUtama),
                    decoration: glassInputDecoration(
                      context,
                      label: 'Kota / Daerah Asal Panen',
                      hint: 'Misal: Padalarang, Bandung Barat',
                      icon: Icons.location_city_rounded,
                    ),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          initialValue: daftarKat.contains(_kategoriDipilih)
                              ? _kategoriDipilih
                              : null,
                          isExpanded: true,
                          dropdownColor: warnaModalSheet(context),
                          decoration: glassInputDecoration(
                            context,
                            label: 'Kategori Lobster',
                            icon: Icons.set_meal_rounded,
                          ),
                          items: daftarKat.map((k) {
                            return DropdownMenuItem<String>(
                              value: k,
                              child: Text(
                                k,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    TextStyle(color: teksUtama, fontSize: 13),
                              ),
                            );
                          }).toList(),
                          onChanged: _sedangBuat
                              ? null
                              : (val) => setState(() => _kategoriDipilih = val),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _beratCtrl,
                          enabled: !_sedangBuat,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: TextStyle(
                            color: teksUtama,
                            fontWeight: FontWeight.bold,
                          ),
                          decoration: glassInputDecoration(
                            context,
                            label: 'Berat (kg)',
                            hint: '5.5',
                            icon: Icons.scale_outlined,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: _catatanQcCtrl,
                    enabled: !_sedangBuat,
                    maxLines: 2,
                    style: TextStyle(color: teksUtama),
                    decoration: glassInputDecoration(
                      context,
                      label: 'Catatan QC / Grade',
                      hint: 'Misal: Aktif, capit lengkap, Grade A',
                      icon: Icons.verified_outlined,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _presetQc.map((preset) {
                      return ActionChip(
                        label: Text(
                          preset,
                          style: TextStyle(fontSize: 11, color: teksUtama),
                        ),
                        onPressed: _sedangBuat
                            ? null
                            : () => setState(() => _catatanQcCtrl.text = preset),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),

                  GlassPrimaryButton(
                    label: 'Buat Batch & Label QR',
                    icon: Icons.qr_code_rounded,
                    isLoading: _sedangBuat,
                    onPressed: _sedangBuat ? null : _buatBatchDanLabel,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTabRiwayatBatch(Color teksUtama, Color teksSekunder) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: ['Semua', StockBatch.statusLabelDicetak, StockBatch.statusMasukStok]
                .map((status) {
              final aktif = _filterRiwayat == status;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(status, style: const TextStyle(fontSize: 12)),
                  selected: aktif,
                  onSelected: (_) => setState(() => _filterRiwayat = status),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: StreamBuilder<List<StockBatch>>(
            stream: BatchQrService.instance.streamDaftarBatch(limit: 40),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const GlassSkeletonList(itemCount: 4);
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: GlassCard(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Gagal memuat daftar batch: ${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: teksSekunder),
                      ),
                    ),
                  ),
                );
              }

              final semua = snapshot.data ?? const <StockBatch>[];
              final tersaring = _filterRiwayat == 'Semua'
                  ? semua
                  : semua.where((b) => b.status == _filterRiwayat).toList();

              if (tersaring.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: GlassCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.qr_code_2_rounded,
                            size: 46,
                            color: teksSekunder.withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Belum Ada Batch Label QR',
                            style: TextStyle(
                              color: teksUtama,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Buat label batch pertama Anda di tab Timbang & Label untuk mulai melacak asal-usul stok.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: teksSekunder,
                              fontSize: 12.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                itemCount: tersaring.length,
                itemBuilder: (context, index) {
                  final batch = tersaring[index];
                  final warnaStatus =
                      batch.status == StockBatch.statusMasukStok
                          ? hijau
                          : batch.status == StockBatch.statusTerjual
                              ? const Color(0xFF3A86FF)
                              : emas;
                  final tglStr = DateFormat('dd MMM, HH:mm')
                      .format(batch.tanggalTimbang);

                  return GlassCard(
                    margin: const EdgeInsets.only(bottom: 11),
                    padding: const EdgeInsets.all(14),
                    borderRadius: 20,
                    onTap: () => _bukaSheetDetailBatch(batch),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.white,
                            border: Border.all(
                              color: warnaStatus.withValues(alpha: 0.6),
                              width: 1.4,
                            ),
                          ),
                          child: QrImageView(
                            data: batch.qrPayload,
                            version: QrVersions.auto,
                            padding: EdgeInsets.zero,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      batch.batchCode,
                                      style: TextStyle(
                                        color: teksUtama,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  badgeStatus(context, batch.status, warnaStatus),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${batch.namaKategori} • ${batch.beratKg.toStringAsFixed(1)} kg',
                                style: TextStyle(
                                  color: merah,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${batch.namaPetani} (${batch.kotaAsal}) • $tglStr',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: teksSekunder,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'Cetak Label PDF 58mm',
                          icon: Icon(
                            Icons.print_rounded,
                            color: teksSekunder,
                            size: 20,
                          ),
                          onPressed: () => _cetakPdfLabel(batch),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _KartuPreviewLabelQr extends StatelessWidget {
  final StockBatch batch;
  final VoidCallback onCetakPdf;
  final VoidCallback onScanMasukStok;
  final VoidCallback? onProsesLangsung;

  const _KartuPreviewLabelQr({
    required this.batch,
    required this.onCetakPdf,
    required this.onScanMasukStok,
    this.onProsesLangsung,
  });

  @override
  Widget build(BuildContext context) {
    final teksUtama = warnaTeksUtama(context);
    final teksSekunder = warnaTeksSekunder(context);
    final waktuStr =
        DateFormat('dd MMM yyyy • HH:mm').format(batch.tanggalTimbang);
    final warnaStatus = batch.status == StockBatch.statusMasukStok
        ? hijau
        : batch.status == StockBatch.statusTerjual
            ? const Color(0xFF3A86FF)
            : emas;

    return GlassCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: merah, width: 1.2),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/logo_saung_lobster.jpeg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.set_meal_rounded, color: merah),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SAUNG LOBSTER',
                      style: TextStyle(
                        color: teksUtama,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        letterSpacing: 1.1,
                      ),
                    ),
                    Text(
                      'Preview Label QR Traceability',
                      style: TextStyle(color: teksSekunder, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              badgeStatus(context, batch.status, warnaStatus),
            ],
          ),
          const SizedBox(height: 16),

          // Kotak QR Putih Kontras Tinggi (siap scan langsung antar-layar saat demo UAS)
          Center(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: merah.withValues(alpha: 0.45),
                  width: 1.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: merah.withValues(alpha: 0.16),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  QrImageView(
                    data: batch.qrPayload,
                    version: QrVersions.auto,
                    size: 185,
                    backgroundColor: Colors.white,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: Color(0xFF1A1113),
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Color(0xFF1A1113),
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: batch.batchCode));
                      GlassFeedbackDialog.show(
                        context,
                        isSuccess: true,
                        title: 'Kode Batch Disalin',
                        message:
                            'Kode ${batch.batchCode} disalin. Dapat ditempel pada menu Input Kode Manual saat demo.',
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: merahTua,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            batch.batchCode,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.copy_rounded,
                            color: Colors.white70,
                            size: 13,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Rincian Label
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: teksSekunder.withValues(alpha: 0.08),
              border: Border.all(
                color: teksSekunder.withValues(alpha: 0.16),
              ),
            ),
            child: Column(
              children: [
                _barisInfoLabel(
                  context,
                  'Jenis / Ukuran',
                  batch.namaKategori,
                  tebal: true,
                ),
                _barisInfoLabel(
                  context,
                  'Berat Aktual',
                  '${batch.beratKg.toStringAsFixed(1)} kg',
                  warnaNilai: hijau,
                  tebal: true,
                ),
                _barisInfoLabel(
                  context,
                  'Mitra Petani',
                  '${batch.namaPetani} (${batch.kotaAsal})',
                ),
                _barisInfoLabel(context, 'Waktu Timbang', waktuStr),
                _barisInfoLabel(context, 'Catatan QC', batch.catatanQc),
              ],
            ),
          ),
          const SizedBox(height: 14),

          GlassPrimaryButton(
            label: 'Cetak / Simpan Label (PDF 58mm)',
            icon: Icons.print_rounded,
            warna: merah,
            onPressed: onCetakPdf,
          ),
          const SizedBox(height: 9),
          GlassPrimaryButton(
            label: 'Langsung Scan / Masuk Stok',
            icon: Icons.qr_code_scanner_rounded,
            warna: hijau,
            onPressed: onScanMasukStok,
          ),
          if (onProsesLangsung != null) ...[
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: onProsesLangsung,
              icon: const Icon(Icons.flash_on_rounded, size: 16, color: emas),
              label: const Text(
                'Demo 1 Perangkat: Buka Verifikasi Restock Batch Ini',
                style: TextStyle(
                  color: emas,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _barisInfoLabel(
    BuildContext context,
    String label,
    String nilai, {
    Color? warnaNilai,
    bool tebal = false,
  }) {
    final teksUtama = warnaTeksUtama(context);
    final teksSekunder = warnaTeksSekunder(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: TextStyle(color: teksSekunder, fontSize: 11.8),
            ),
          ),
          Expanded(
            child: Text(
              nilai,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: warnaNilai ?? teksUtama,
                fontSize: 12,
                fontWeight: tebal ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
