import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:saunglobster/models/intake_session.dart';
import 'package:saunglobster/models/pasokan.dart';
import 'package:saunglobster/models/pesanan_restoran.dart';
import 'package:saunglobster/screens/detail_transaksi_page.dart';
import 'package:saunglobster/screens/kelola_member_page.dart';
import 'package:saunglobster/screens/pos_timbang_page.dart';
import 'package:saunglobster/screens/scan_qr_restock_page.dart';
import 'package:saunglobster/services/pdf_report_service.dart';
import 'package:saunglobster/state/data_saung_lobster.dart';
import 'package:saunglobster/widgets/komponen_ui.dart';

// =====================================================
// HELPER FORM ADMIN (KATEGORI, SESI PENERIMAAN, FLASH STOCK, ORDER)
// =====================================================
void bukaDialogSesiPenerimaanAdmin(BuildContext context) {
  final data = DataSaungLobster.instance;
  final judulCtrl = TextEditingController(
    text: 'Penerimaan Panen ${DateFormat('dd MMM').format(DateTime.now())}',
  );
  final lokasiCtrl = TextEditingController(text: data.gudangAlamat);
  final kuotaCtrl = TextEditingController(text: '50');
  final danaCtrl = TextEditingController(text: '10000000');
  int durasiJam = 12;
  bool sedangSimpan = false;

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
                    'Buka Sesi Penerimaan Panen',
                    style: TextStyle(
                      color: teksUtama,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Petani akan melihat sesi ini secara real-time beserta sisa kuota kg.',
                    style: TextStyle(color: teksSekunder, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: judulCtrl,
                    enabled: !sedangSimpan,
                    style: TextStyle(color: teksUtama),
                    decoration: glassInputDecoration(
                      innerContext,
                      label: 'Judul Sesi Penerimaan',
                      hint: 'Misal: Panen Raya Akhir Pekan',
                      icon: Icons.campaign_outlined,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: lokasiCtrl,
                    enabled: !sedangSimpan,
                    maxLines: 2,
                    style: TextStyle(color: teksUtama),
                    decoration: glassInputDecoration(
                      innerContext,
                      label: 'Lokasi / Gudang Penerimaan',
                      icon: Icons.warehouse_outlined,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: kuotaCtrl,
                          enabled: !sedangSimpan,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: TextStyle(color: teksUtama),
                          decoration: glassInputDecoration(
                            innerContext,
                            label: 'Target Kuota (kg)',
                            icon: Icons.scale_outlined,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: danaCtrl,
                          enabled: !sedangSimpan,
                          keyboardType: TextInputType.number,
                          style: TextStyle(color: teksUtama),
                          decoration: glassInputDecoration(
                            innerContext,
                            label: 'Dana Tampung (Rp)',
                            icon: Icons.payments_outlined,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Durasi Sesi Dibuka:',
                    style: TextStyle(
                      color: teksSekunder,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [6, 12, 24, 48].map((jam) {
                      return ChoiceChip(
                        label: Text('$jam Jam'),
                        selected: durasiJam == jam,
                        onSelected: sedangSimpan
                            ? null
                            : (_) => setSheetState(() => durasiJam = jam),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  GlassPrimaryButton(
                    label: 'Buka Sesi Sekarang',
                    icon: Icons.check_circle_outline_rounded,
                    warna: hijau,
                    isLoading: sedangSimpan,
                    onPressed: sedangSimpan
                        ? null
                        : () async {
                            final kuota = double.tryParse(
                                  kuotaCtrl.text.trim().replaceAll(',', '.'),
                                ) ??
                                0;
                            final dana =
                                double.tryParse(danaCtrl.text.trim()) ?? 0;

                            setSheetState(() => sedangSimpan = true);
                            final err = await data.bukaSesiPenerimaan(
                              judul: judulCtrl.text,
                              lokasi: lokasiCtrl.text,
                              latitude: data.gudangLat,
                              longitude: data.gudangLng,
                              targetKuotaKg: kuota,
                              danaTampung: dana,
                              durasi: Duration(hours: durasiJam),
                            );

                            if (!sheetContext.mounted) return;
                            setSheetState(() => sedangSimpan = false);

                            if (err != null) {
                              await GlassFeedbackDialog.show(
                                innerContext,
                                isSuccess: false,
                                title: 'Gagal Membuka Sesi',
                                message: err,
                              );
                              return;
                            }

                            Navigator.pop(sheetContext);
                            if (context.mounted) {
                              await GlassFeedbackDialog.show(
                                context,
                                isSuccess: true,
                                title: 'Sesi Penerimaan Dibuka',
                                message:
                                    'Sesi "${judulCtrl.text.trim()}" (kuota ${kuota.toStringAsFixed(0)} kg, aktif $durasiJam jam) kini tampil real-time di aplikasi Petani.',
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

void bukaDialogAturFlashStock(BuildContext context) {
  final data = DataSaungLobster.instance;
  int jamDipilih = 4;
  final customJamCtrl = TextEditingController();
  bool sedangSimpan = false;

  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (innerContext, setDialogState) {
          final teksUtama = warnaTeksUtama(innerContext);
          final teksSekunder = warnaTeksSekunder(innerContext);

          return AlertDialog(
            title: Text(
              'Atur / Perpanjang Flash Stock',
              style: TextStyle(color: teksUtama),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Timer hitung mundur di Katalog Restoran akan otomatis sinkron dengan durasi baru ini.',
                    style: TextStyle(color: teksSekunder, fontSize: 12.5),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [2, 4, 8, 12, 24].map((jam) {
                      return ChoiceChip(
                        label: Text('$jam Jam'),
                        selected:
                            customJamCtrl.text.isEmpty && jamDipilih == jam,
                        onSelected: sedangSimpan
                            ? null
                            : (_) => setDialogState(() {
                                  jamDipilih = jam;
                                  customJamCtrl.clear();
                                }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: customJamCtrl,
                    enabled: !sedangSimpan,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setDialogState(() {}),
                    style: TextStyle(color: teksUtama),
                    decoration: glassInputDecoration(
                      innerContext,
                      label: 'Atau durasi custom (jam)',
                      hint: 'Misal: 6',
                      icon: Icons.timer_outlined,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed:
                    sedangSimpan ? null : () => Navigator.pop(dialogContext),
                child: Text('Batal', style: TextStyle(color: teksSekunder)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: merah,
                  foregroundColor: Colors.white,
                ),
                onPressed: sedangSimpan
                    ? null
                    : () async {
                        final custom = int.tryParse(customJamCtrl.text.trim());
                        final jamFinal =
                            (custom != null && custom > 0) ? custom : jamDipilih;

                        setDialogState(() => sedangSimpan = true);
                        final err = await data.perpanjangFlashStock(
                          Duration(hours: jamFinal),
                        );

                        if (!dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        if (context.mounted) {
                          await GlassFeedbackDialog.show(
                            context,
                            isSuccess: err == null,
                            title: err == null
                                ? 'Flash Stock Diperpanjang'
                                : 'Gagal Memperpanjang',
                            message: err ??
                                'Sesi Flash Stock Segar kini aktif selama $jamFinal jam ke depan.',
                          );
                        }
                      },
                child: Text(sedangSimpan ? 'Menyimpan...' : 'Simpan'),
              ),
            ],
          );
        },
      );
    },
  );
}

class KartuKontrolSesiPenerimaan extends StatelessWidget {
  const KartuKontrolSesiPenerimaan({super.key});

  @override
  Widget build(BuildContext context) {
    final data = DataSaungLobster.instance;
    final aktif = data.sesiPenerimaanAktif;
    final teksUtama = warnaTeksUtama(context);
    final teksSekunder = warnaTeksSekunder(context);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 22,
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
                  color: (aktif.isNotEmpty ? hijau : merah)
                      .withValues(alpha: 0.16),
                  border: Border.all(
                    color: (aktif.isNotEmpty ? hijau : merah)
                        .withValues(alpha: 0.45),
                  ),
                ),
                child: Icon(
                  aktif.isNotEmpty
                      ? Icons.sensors_rounded
                      : Icons.event_available_rounded,
                  color: aktif.isNotEmpty ? hijau : merah,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sesi Penerimaan Panen',
                      style: TextStyle(
                        color: teksUtama,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      aktif.isEmpty
                          ? 'Belum ada sesi penerimaan aktif saat ini'
                          : '${aktif.length} sesi aktif dibuka untuk Mitra Panen',
                      style: TextStyle(color: teksSekunder, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              badgeStatus(
                context,
                aktif.isNotEmpty ? 'AKTIF' : 'TUTUP',
                aktif.isNotEmpty ? hijau : teksSekunder,
              ),
            ],
          ),
          if (aktif.isNotEmpty) ...[
            const SizedBox(height: 14),
            ...aktif.map((IntakeSession s) {
              final batasStr = DateFormat('dd MMM, HH:mm').format(s.bukaHingga);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: isTemaGelap(context)
                      ? Colors.white.withValues(alpha: 0.05)
                      : hijau.withValues(alpha: 0.06),
                  border: Border.all(
                    color: hijau.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            s.judul,
                            style: TextStyle(
                              color: teksUtama,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Text(
                          'Batas: $batasStr',
                          style: TextStyle(
                            color: teksSekunder,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dana Tampung: ${rupiah(s.danaTampung)} • Sisa Kuota: ${s.sisaKuotaKg.toStringAsFixed(1)} kg',
                      style: TextStyle(
                        color: teksSekunder,
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Terisi ${s.terisiKg.toStringAsFixed(1)} / ${s.targetKuotaKg.toStringAsFixed(1)} kg',
                          style: const TextStyle(
                            color: hijau,
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${(s.rasioTerisi * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            color: teksUtama,
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: s.rasioTerisi,
                        minHeight: 7,
                        backgroundColor: hijau.withValues(alpha: 0.16),
                        valueColor: const AlwaysStoppedAnimation<Color>(hijau),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: merah,
                          side: BorderSide(color: merah.withValues(alpha: 0.6)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                        onPressed: () async {
                          final err = await data.tutupSesiPenerimaan(s.id);
                          if (!context.mounted) return;
                          await GlassFeedbackDialog.show(
                            context,
                            isSuccess: err == null,
                            title: err == null
                                ? 'Sesi Ditutup'
                                : 'Gagal Menutup Sesi',
                            message: err ??
                                'Sesi penerimaan "${s.judul}" telah ditutup.',
                          );
                        },
                        icon: const Icon(Icons.stop_circle_outlined, size: 16),
                        label: const Text(
                          'Tutup Sesi',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
          const SizedBox(height: 8),
          GlassPrimaryButton(
            label: 'Buka Sesi Penerimaan',
            icon: Icons.add_alarm_rounded,
            warna: hijau,
            onPressed: () => bukaDialogSesiPenerimaanAdmin(context),
          ),
        ],
      ),
    );
  }
}

void bukaDialogKategoriAdmin(
  BuildContext context, {
  String? editKategori,
}) {
  final data = DataSaungLobster.instance;
  final isEdit = editKategori != null;

  final namaCtrl = TextEditingController(text: editKategori ?? '');
  final beliCtrl = TextEditingController(
    text: isEdit ? (data.hargaBeli[editKategori] ?? 0).toStringAsFixed(0) : '',
  );
  final jualCtrl = TextEditingController(
    text: isEdit ? (data.hargaJual[editKategori] ?? 0).toStringAsFixed(0) : '',
  );
  final stokCtrl = TextEditingController(
    text: isEdit ? (data.stok[editKategori] ?? 0).toStringAsFixed(1) : '0',
  );

  showDialog(
    context: context,
    builder: (dialogContext) {
      final teksUtama = warnaTeksUtama(dialogContext);
      final teksSekunder = warnaTeksSekunder(dialogContext);

      return AlertDialog(
        title: Text(
          isEdit ? 'Edit Ukuran & Stok' : 'Tambah Kategori Baru',
          style: TextStyle(color: teksUtama),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: namaCtrl,
                style: TextStyle(color: teksUtama),
                decoration: glassInputDecoration(
                  dialogContext,
                  label: 'Nama Ukuran / Produk',
                  hint: 'Misal: Lobster 6 Inch',
                  icon: Icons.category_outlined,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: beliCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: teksUtama),
                decoration: glassInputDecoration(
                  dialogContext,
                  label: 'Harga Beli (Rp/kg)',
                  icon: Icons.shopping_basket_outlined,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: jualCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: teksUtama),
                decoration: glassInputDecoration(
                  dialogContext,
                  label: 'Harga Jual (Rp/kg)',
                  icon: Icons.sell_outlined,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: stokCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(color: teksUtama),
                decoration: glassInputDecoration(
                  dialogContext,
                  label: 'Stok Gudang (kg)',
                  icon: Icons.inventory_2_outlined,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text('Batal', style: TextStyle(color: teksSekunder)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: merah,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final beli = double.tryParse(beliCtrl.text.trim()) ?? -1;
              final jual = double.tryParse(jualCtrl.text.trim()) ?? -1;
              final stokVal = double.tryParse(
                    stokCtrl.text.trim().replaceAll(',', '.'),
                  ) ??
                  -1;

              final err = isEdit
                  ? await data.editKategori(
                      kategoriLama: editKategori,
                      namaBaru: namaCtrl.text,
                      beli: beli,
                      jual: jual,
                      stokBaru: stokVal,
                    )
                  : await data.tambahKategoriBaru(
                      namaKategori: namaCtrl.text,
                      beli: beli,
                      jual: jual,
                      stokAwal: stokVal,
                    );

              if (!dialogContext.mounted) return;
              if (err != null) {
                await GlassFeedbackDialog.show(
                  dialogContext,
                  isSuccess: false,
                  title: 'Gagal Menyimpan Kategori',
                  message: err,
                );
                return;
              }
              Navigator.pop(dialogContext);
              if (context.mounted) {
                await GlassFeedbackDialog.show(
                  context,
                  isSuccess: true,
                  title: isEdit ? 'Kategori Diperbarui' : 'Kategori Ditambahkan',
                  message: isEdit
                      ? 'Kategori, harga & stok berhasil disinkronkan ke Firestore.'
                      : 'Kategori "${namaCtrl.text.trim()}" berhasil ditambahkan ke katalog.',
                );
              }
            },
            child: Text(isEdit ? 'Simpan' : 'Tambah'),
          ),
        ],
      );
    },
  );
}

void bukaFormPesananAdmin(
  BuildContext context, {
  PesananRestoran? editItem,
}) {
  final data = DataSaungLobster.instance;
  if (data.daftarKategori.isEmpty) {
    GlassFeedbackDialog.show(
      context,
      isSuccess: false,
      title: 'Katalog Belum Tersedia',
      message: 'Tambahkan minimal satu kategori produk sebelum mencatat order.',
    );
    return;
  }
  final namaCtrl = TextEditingController(text: editItem?.namaRestoran ?? '');
  final hpCtrl = TextEditingController(text: editItem?.noHp ?? '');
  final alamatCtrl = TextEditingController(
    text: editItem?.alamat ?? 'Jl. Bujanggamanik No. 05, Kota Baru Parahyangan',
  );

  String kategoriTerpilih = editItem?.kategori ?? data.daftarKategori.first;
  if (!data.daftarKategori.contains(kategoriTerpilih)) {
    kategoriTerpilih = data.daftarKategori.first;
  }
  String kondisiOrder = editItem?.kondisiOrder ?? 'Lobster Hidup';
  String jenisKemasan = editItem?.jenisKemasan ?? 'Kardus';
  String metodeBayar = editItem?.metodePembayaran ??
      DataSaungLobster.daftarMetodeBayarResto.first;

  final beratCtrl = TextEditingController(
    text: editItem != null ? editItem.beratKg.toString() : '',
  );
  final hargaCtrl = TextEditingController(
    text: (editItem?.hargaJualPerKg ?? data.hargaJual[kategoriTerpilih] ?? 0)
        .toStringAsFixed(0),
  );
  final catatanCtrl = TextEditingController(text: editItem?.catatan ?? '');
  bool isLunas = editItem?.isLunas ?? false;

  showDialog(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (innerContext, setDialogState) {
          final teksUtama = warnaTeksUtama(innerContext);
          final teksSekunder = warnaTeksSekunder(innerContext);
          final sisaStok = data.stok[kategoriTerpilih] ?? 0;

          return AlertDialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 24,
            ),
            title: Text(
              editItem == null ? 'Catat Pesanan Baru' : 'Ubah Pesanan',
              style: TextStyle(color: teksUtama),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: namaCtrl,
                      style: TextStyle(color: teksUtama),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'Nama Restoran / Pembeli',
                        icon: Icons.storefront_outlined,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: hpCtrl,
                      keyboardType: TextInputType.phone,
                      style: TextStyle(color: teksUtama),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'No. WhatsApp',
                        icon: Icons.phone_outlined,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: alamatCtrl,
                      style: TextStyle(color: teksUtama),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'Alamat (Kota Baru Parahyangan)',
                        icon: Icons.location_on_outlined,
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      key: ValueKey(kategoriTerpilih),
                      initialValue: kategoriTerpilih,
                      isExpanded: true,
                      dropdownColor: warnaDropdownMenu(innerContext),
                      style: TextStyle(color: teksUtama, fontSize: 14),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'Ukuran Lobster',
                        icon: Icons.category_outlined,
                      ),
                      items: data.daftarKategori.map((k) {
                        return DropdownMenuItem(
                          value: k,
                          child: Text(k, overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            kategoriTerpilih = val;
                            hargaCtrl.text =
                                (data.hargaJual[val] ?? 0).toStringAsFixed(0);
                          });
                        }
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 10),
                      child: Text(
                        'Stok tersedia: ${sisaStok.toStringAsFixed(1)} kg',
                        style: const TextStyle(
                          fontSize: 12,
                          color: hijau,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextField(
                      controller: beratCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: TextStyle(color: teksUtama),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'Berat Pesanan (kg)',
                        icon: Icons.scale_outlined,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: hargaCtrl,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: teksUtama),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'Harga Jual (Rp/kg)',
                        icon: Icons.payments_outlined,
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      key: ValueKey(jenisKemasan),
                      initialValue: jenisKemasan,
                      isExpanded: true,
                      dropdownColor: warnaDropdownMenu(innerContext),
                      style: TextStyle(color: teksUtama, fontSize: 13.5),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'Kemasan Pengiriman',
                        icon: Icons.inventory_2_outlined,
                      ),
                      items: DataSaungLobster.daftarWadah.map((w) {
                        final biaya = DataSaungLobster.tarifKemasan[w] ?? 0;
                        final teks = biaya <= 0
                            ? '$w (Gratis)'
                            : '$w (+${rupiah(biaya)})';
                        return DropdownMenuItem(
                          value: w,
                          child: Text(
                            teks,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => jenisKemasan = val);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      key: ValueKey(metodeBayar),
                      initialValue: metodeBayar,
                      isExpanded: true,
                      dropdownColor: warnaDropdownMenu(innerContext),
                      style: TextStyle(color: teksUtama, fontSize: 13.5),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'Metode Pembayaran',
                        icon: Icons.account_balance_wallet_outlined,
                      ),
                      items: DataSaungLobster.daftarMetodeBayarResto.map((m) {
                        return DropdownMenuItem(
                          value: m,
                          child: Text(
                            m,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => metodeBayar = val);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      key: ValueKey(kondisiOrder),
                      initialValue: kondisiOrder,
                      isExpanded: true,
                      dropdownColor: warnaDropdownMenu(innerContext),
                      style: TextStyle(color: teksUtama, fontSize: 14),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'Kondisi Pesanan',
                        icon: Icons.verified_user_outlined,
                      ),
                      items: const ['Lobster Hidup', 'Segar Dingin']
                          .map(
                            (k) => DropdownMenuItem(
                              value: k,
                              child: Text(k, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => kondisiOrder = val);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: catatanCtrl,
                      style: TextStyle(color: teksUtama),
                      decoration: glassInputDecoration(
                        innerContext,
                        label: 'Catatan (Opsional)',
                        icon: Icons.notes_outlined,
                      ),
                    ),
                    if (editItem == null)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Sudah Lunas',
                          style: TextStyle(color: teksUtama, fontSize: 13),
                        ),
                        value: isLunas,
                        activeColor: hijau,
                        onChanged: (v) {
                          setDialogState(() => isLunas = v ?? false);
                        },
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text('Batal', style: TextStyle(color: teksSekunder)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: merah,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final berat = double.tryParse(
                        beratCtrl.text.trim().replaceAll(',', '.'),
                      ) ??
                      0;
                  final harga = double.tryParse(hargaCtrl.text.trim()) ?? 0;

                  final err = editItem == null
                      ? await data.tambahPesanan(
                          namaRestoran: namaCtrl.text,
                          noHp: hpCtrl.text,
                          alamat: alamatCtrl.text,
                          kategori: kategoriTerpilih,
                          beratKg: berat,
                          hargaJualPerKg: harga,
                          isLunas: isLunas,
                          catatan: catatanCtrl.text,
                          kondisiOrder: kondisiOrder,
                          jenisKemasan: jenisKemasan,
                          metodePembayaran: metodeBayar,
                        )
                      : await data.editPesanan(
                          orderLama: editItem,
                          namaRestoran: namaCtrl.text,
                          noHp: hpCtrl.text,
                          alamat: alamatCtrl.text,
                          kategori: kategoriTerpilih,
                          beratKg: berat,
                          hargaJualPerKg: harga,
                          catatan: catatanCtrl.text,
                          kondisiOrder: kondisiOrder,
                          jenisKemasan: jenisKemasan,
                          metodePembayaran: metodeBayar,
                        );

                  if (!dialogContext.mounted) return;
                  if (err != null) {
                    await GlassFeedbackDialog.show(
                      dialogContext,
                      isSuccess: false,
                      title: 'Gagal Menyimpan Pesanan',
                      message: err,
                    );
                    return;
                  }

                  Navigator.pop(dialogContext);
                  if (context.mounted) {
                    await GlassFeedbackDialog.show(
                      context,
                      isSuccess: true,
                      title: editItem == null
                          ? 'Pesanan Dicatat'
                          : 'Pesanan Diperbarui',
                      message: editItem == null
                          ? 'Pesanan berhasil disimpan ke Firestore & stok gudang otomatis dipotong melalui transaksi.'
                          : 'Perubahan pesanan & penyesuaian stok berhasil disimpan.',
                    );
                  }
                },
                child: Text(editItem == null ? 'Simpan' : 'Update'),
              ),
            ],
          );
        },
      );
    },
  );
}

// =====================================================
// 1. BERANDA ANALITIK ADMIN + LAPORAN KEUNTUNGAN HPP + FILTER TANGGAL & PDF
// =====================================================
class BerandaAdmin extends StatefulWidget {
  final ValueChanged<int>? onPindahTab;

  const BerandaAdmin({super.key, this.onPindahTab});

  @override
  State<BerandaAdmin> createState() => _BerandaAdminState();
}

class _BerandaAdminState extends State<BerandaAdmin> {
  String _filterPeriode = 'Semua';
  bool _sedangExportPdf = false;

  static const List<String> _opsiPeriode = [
    'Hari Ini',
    '7 Hari',
    'Bulan Ini',
    'Semua',
  ];

  bool _masukPeriode(DateTime? createdAt, String tanggalStr) {
    if (_filterPeriode == 'Semua') return true;
    final dt = createdAt ?? DateTime.tryParse(tanggalStr) ?? DateTime.now();
    final now = DateTime.now();
    if (_filterPeriode == 'Hari Ini') {
      return dt.year == now.year && dt.month == now.month && dt.day == now.day;
    }
    if (_filterPeriode == '7 Hari') {
      final batas = DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 6));
      return !dt.isBefore(batas);
    }
    if (_filterPeriode == 'Bulan Ini') {
      return dt.year == now.year && dt.month == now.month;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: DataSaungLobster.instance,
      builder: (context, _) {
        final data = DataSaungLobster.instance;
        if (data.isLoadingFirestore) {
          return const GlassSkeletonList(itemCount: 4);
        }
        if (data.firestoreError != null) {
          return GlassErrorStateCard(
            message: data.firestoreError!,
            onRetry: data.muatUlangFirestore,
          );
        }

        final akun = data.akunAktif;
        final teksUtama = warnaTeksUtama(context);
        final teksSekunder = warnaTeksSekunder(context);
        final stokTipis = data.kategoriStokMenipis;
        final panenPending =
            data.pasokan.where((p) => p.status == 'Menunggu').take(2).toList();
        final orderAktif = data.pesanan
            .where((o) => o.statusKirim != 'Selesai')
            .take(2)
            .toList();

        // Filter transaksi berdasarkan ChoiceChip rentang tanggal
        final filteredOrders = data.pesanan
            .where((o) => _masukPeriode(o.createdAt, o.tanggal))
            .toList();
        final filteredSupplies = data.pasokan
            .where((p) => _masukPeriode(p.createdAt, p.tanggal))
            .toList();

        final double omzetPeriode =
            filteredOrders.fold(0, (a, o) => a + o.totalHarga);
        final double modalHppPeriode =
            filteredOrders.fold(0, (a, o) => a + o.modalProduk);
        final double labaKotorPeriode =
            filteredOrders.fold(0, (a, o) => a + o.labaOrder);
        final double labaLunasPeriode = filteredOrders
            .where((o) => o.isLunas)
            .fold(0, (a, o) => a + o.labaOrder);
        final double potensiTempoPeriode = filteredOrders
            .where((o) => !o.isLunas)
            .fold(0, (a, o) => a + o.labaOrder);
        final double piutangTempoPeriode = filteredOrders
            .where((o) => !o.isLunas)
            .fold(0, (a, o) => a + o.totalHarga);
        final int jumlahTempoPeriode =
            filteredOrders.where((o) => !o.isLunas).length;
        final double omzetProdukPeriode =
            filteredOrders.fold(0, (a, o) => a + o.subtotalProduk);
        final double persenMarginPeriode = omzetProdukPeriode <= 0
            ? 0
            : (labaKotorPeriode / omzetProdukPeriode) * 100;
        final double rasioLunasPeriode = omzetPeriode <= 0
            ? 1.0
            : ((omzetPeriode - piutangTempoPeriode) / omzetPeriode)
                .clamp(0.0, 1.0);

        final suppliesDiterimaPeriode =
            filteredSupplies.where((p) => p.status == 'Diterima').toList();
        final double volumePanenPeriode =
            suppliesDiterimaPeriode.fold(0, (a, p) => a + p.beratDiterima);
        final double kewajibanPetaniPeriode = suppliesDiterimaPeriode
            .where((p) => !p.danaDicairkan)
            .fold(0, (a, p) => a + p.totalBayar);
        final int jmlBelumCairPeriode = suppliesDiterimaPeriode
            .where((p) => !p.danaDicairkan)
            .length;

        return RefreshIndicator(
          color: merah,
          onRefresh: data.muatUlangFirestore,
          child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 118),
          children: [
            GlassCard(
              tintColor: merah,
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Halo, ${akun?.nama ?? 'Admin'}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (akun?.isVerified == true)
                              badgeTerverifikasi(
                                context,
                                onColoredBanner: true,
                              ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            const Icon(
                              Icons.pin_drop_rounded,
                              color: Colors.white70,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                akun?.titikLokasi ??
                                    'Gudang Kota Baru Parahyangan',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                    child: const Icon(
                      Icons.set_meal_rounded,
                      size: 30,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            const KartuKontrolSesiPenerimaan(),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: GlassCard(
                    padding: const EdgeInsets.all(14),
                    borderRadius: 20,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PosTimbangPage(),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: merah.withValues(alpha: 0.16),
                            border: Border.all(
                              color: merah.withValues(alpha: 0.45),
                            ),
                          ),
                          child: const Icon(
                            Icons.qr_code_2_rounded,
                            color: merah,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pos Timbang & QR',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: teksUtama,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.2,
                                ),
                              ),
                              Text(
                                'Cetak Label 58mm',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: teksSekunder,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlassCard(
                    padding: const EdgeInsets.all(14),
                    borderRadius: 20,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ScanQrRestockPage(),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hijau.withValues(alpha: 0.16),
                            border: Border.all(
                              color: hijau.withValues(alpha: 0.45),
                            ),
                          ),
                          child: const Icon(
                            Icons.qr_code_scanner_rounded,
                            color: hijau,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Scan QR Restock',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: teksUtama,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.2,
                                ),
                              ),
                              Text(
                                'Restock & Lacak',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: teksSekunder,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            kartuMenu(
              context,
              ikon: Icons.groups_rounded,
              judul: 'Kelola Member & Radius Layanan',
              keterangan:
                  'Verifikasi petani/restoran & atur radius aktif (${data.maxRadiusKm.toStringAsFixed(0)} km)',
              warna: emas,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const KelolaMemberPage(),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),

            judulBagian(context, 'Ringkasan Operasional'),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _opsiPeriode.map((p) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8, bottom: 10),
                    child: ChoiceChip(
                      label: Text(p),
                      selected: _filterPeriode == p,
                      onSelected: (_) => setState(() => _filterPeriode = p),
                    ),
                  );
                }).toList(),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final tileWidth = (constraints.maxWidth - 12) / 2;
                final aspectRatio = (tileWidth / 118).clamp(1.18, 1.85);
                return GridView.count(
                  padding: EdgeInsets.zero,
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: aspectRatio,
                  children: [
                    GlassStatCard(
                      judul: 'Total Stok',
                      nilai: '${data.totalStok.toStringAsFixed(1)} kg',
                      ikon: Icons.warehouse_rounded,
                      warna: hijau,
                    ),
                    GlassStatCard(
                      judul: 'Panen ($_filterPeriode)',
                      nilai: '${volumePanenPeriode.toStringAsFixed(1)} kg',
                      ikon: Icons.scale_rounded,
                      warna: emas,
                    ),
                    GlassStatCard(
                      judul: 'Order ($_filterPeriode)',
                      nilai: '${filteredOrders.length} order',
                      ikon: Icons.local_shipping_rounded,
                      warna: const Color(0xFF3A86FF),
                    ),
                    GlassStatCard(
                      judul: 'Omzet ($_filterPeriode)',
                      nilai: rupiah(omzetPeriode),
                      ikon: Icons.payments_rounded,
                      warna: merah,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),

            // LAPORAN KEUNTUNGAN & ARUS KAS ADMIN (BERBASIS HPP + FILTER PERIODE)
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Keuntungan & Arus Kas ($_filterPeriode)',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: teksUtama,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      badgeStatus(
                        context,
                        'Margin ${persenMarginPeriode.toStringAsFixed(1)}%',
                        hijau,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Sorotan Laba Kotor + Terealisasi + Tempo
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: hijau.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: hijau.withValues(alpha: 0.30)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Laba Terealisasi (Lunas)',
                                style: TextStyle(
                                  color: teksSekunder,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '+${rupiah(labaLunasPeriode)}',
                                style: const TextStyle(
                                  color: hijau,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Potensi Laba Tempo',
                                style: TextStyle(
                                  color: teksSekunder,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '+${rupiah(potensiTempoPeriode)}',
                                style: const TextStyle(
                                  color: emas,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: _kolomKeuangan(
                          context,
                          'Omzet Jual',
                          omzetPeriode,
                          const Color(0xFF3A86FF),
                        ),
                      ),
                      Expanded(
                        child: _kolomKeuangan(
                          context,
                          'Modal HPP',
                          modalHppPeriode,
                          teksUtama,
                        ),
                      ),
                      Expanded(
                        child: _kolomKeuangan(
                          context,
                          'Total Laba',
                          labaKotorPeriode,
                          hijau,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: rasioLunasPeriode,
                      minHeight: 7,
                      backgroundColor: merah.withValues(alpha: 0.18),
                      valueColor: const AlwaysStoppedAnimation<Color>(hijau),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Piutang Tempo Resto ($jumlahTempoPeriode order)',
                        style: TextStyle(color: teksSekunder, fontSize: 11),
                      ),
                      Text(
                        rupiah(piutangTempoPeriode),
                        style: TextStyle(
                          color: piutangTempoPeriode > 0 ? emas : hijau,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Kewajiban Cair ke Petani ($jmlBelumCairPeriode item)',
                        style: TextStyle(color: teksSekunder, fontSize: 11),
                      ),
                      Text(
                        rupiah(kewajibanPetaniPeriode),
                        style: TextStyle(
                          color: kewajibanPetaniPeriode > 0 ? merah : hijau,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GlassPrimaryButton(
                    label: 'Export Rekap Laba HPP (PDF)',
                    icon: Icons.picture_as_pdf_rounded,
                    isLoading: _sedangExportPdf,
                    onPressed: _sedangExportPdf
                        ? null
                        : () async {
                            setState(() => _sedangExportPdf = true);
                            try {
                              await PdfReportService.instance
                                  .cetakRekapLabaAdminPdf(
                                labelPeriode: _filterPeriode,
                                orders: filteredOrders,
                                supplies: filteredSupplies,
                              );
                            } catch (e) {
                              if (context.mounted) {
                                await GlassFeedbackDialog.show(
                                  context,
                                  isSuccess: false,
                                  title: 'Gagal Export PDF',
                                  message:
                                      'Tidak dapat membuat laporan PDF saat ini. ($e)',
                                );
                              }
                            } finally {
                              if (mounted) {
                                setState(() => _sedangExportPdf = false);
                              }
                            }
                          },
                  ),
                ],
              ),
            ),

            if (stokTipis.isNotEmpty) ...[
              const SizedBox(height: 14),
              GlassCard(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: emas,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Peringatan Stok Menipis (≤ 8 kg)',
                            style: TextStyle(
                              color: teksUtama,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Text(
                          'Ketuk restock',
                          style: TextStyle(color: teksSekunder, fontSize: 11),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: stokTipis.map((k) {
                        final sisa = data.stok[k] ?? 0;
                        return ActionChip(
                          avatar: const Icon(
                            Icons.add_circle_outline,
                            size: 16,
                            color: emas,
                          ),
                          label: Text('$k (${sisa.toStringAsFixed(1)} kg)'),
                          onPressed: () =>
                              bukaDialogKategoriAdmin(context, editKategori: k),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),

            GlassBarChart(
              judul: 'Analitik Stok per Ukuran',
              subjudul: 'Real-time (kg)',
              data: data.analitikStokPerKategori,
              warnaBar: merah,
            ),
            const SizedBox(height: 16),

            if (panenPending.isNotEmpty || orderAktif.isNotEmpty) ...[
              judulBagian(context, 'Antrean Perlu Tindakan'),
              ...panenPending.map((p) {
                final jarak = data
                    .jarakDariGudang(p.latitude, p.longitude)
                    .toStringAsFixed(1);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: kartuMenu(
                    context,
                    ikon: Icons.move_to_inbox_rounded,
                    judul: 'Panen: ${p.namaPetani} (${p.jumlah} kg)',
                    keterangan:
                        '${p.kategori} • $jarak km • Menunggu verifikasi',
                    warna: emas,
                    onTap: () => widget.onPindahTab?.call(1),
                  ),
                );
              }),
              ...orderAktif.map((o) {
                final jarak = data
                    .jarakDariGudang(o.latitude, o.longitude)
                    .toStringAsFixed(1);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: kartuMenu(
                    context,
                    ikon: Icons.local_shipping_rounded,
                    judul: 'Order: ${o.namaRestoran} (${o.beratKg} kg)',
                    keterangan:
                        '${o.kategori} • ${o.statusKirim} • $jarak km',
                    warna: const Color(0xFF3A86FF),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DetailPesananPage(
                            pesanan: o,
                            isAdmin: true,
                          ),
                        ),
                      );
                    },
                  ),
                );
              }),
            ],

            judulBagian(context, 'Modul Operasional'),
            kartuMenu(
              context,
              ikon: Icons.inventory_2_rounded,
              judul: 'Kelola Stok, Ukuran & Harga',
              keterangan:
                  '${data.daftarKategori.length} ukuran aktif • tambah/edit/hapus lewat GUI',
              warna: hijau,
              onTap: () => widget.onPindahTab?.call(2),
            ),
            const SizedBox(height: 10),
            kartuMenu(
              context,
              ikon: Icons.receipt_long_rounded,
              judul: 'Semua Pesanan & Jarak Kirim',
              keterangan:
                  '${data.daftarMitraRestoranUnik.length} pelanggan • ${data.pesanan.length} total order',
              warna: merah,
              onTap: () => widget.onPindahTab?.call(3),
            ),
          ],
        ),
        );
      },
    );
  }

  Widget _kolomKeuangan(
    BuildContext context,
    String label,
    double nilai,
    Color warna,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: warnaTeksSekunder(context), fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          rupiah(nilai),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: warna,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

// =====================================================
// 2. PENERIMAAN PANEN PETANI (JARAK KM + CAIRKAN DANA)
// =====================================================
class PenerimaanPage extends StatefulWidget {
  const PenerimaanPage({super.key});

  @override
  State<PenerimaanPage> createState() => _PenerimaanPageState();
}

class _PenerimaanPageState extends State<PenerimaanPage> {
  String kataKunci = '';
  String? filterStatus;

  void _periksaPasokan(BuildContext context, Pasokan p) {
    final beratController = TextEditingController(text: p.jumlah.toString());

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: warnaModalSheet(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        final teksUtama = warnaTeksUtama(sheetContext);
        final teksSekunder = warnaTeksSekunder(sheetContext);

        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 24,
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
                'Verifikasi Timbangan',
                style: TextStyle(
                  color: teksUtama,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Mitra: ${p.namaPetani} • ${p.kategori} (Diajukan ${p.jumlah} kg)',
                style: TextStyle(color: teksSekunder, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: beratController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(color: teksUtama),
                decoration: glassInputDecoration(
                  sheetContext,
                  label: 'Berat aktual diterima (kg)',
                  icon: Icons.scale_outlined,
                ),
              ),
              const SizedBox(height: 18),
              GlassSlideToConfirm(
                label: 'Geser untuk ACC Timbangan',
                accentColor: hijau,
                onConfirmed: () async {
                  final berat = double.tryParse(
                    beratController.text.replaceAll(',', '.'),
                  );
                  if (berat == null) {
                    await GlassFeedbackDialog.show(
                      sheetContext,
                      isSuccess: false,
                      title: 'Berat Tidak Valid',
                      message: 'Masukkan angka berat timbangan yang valid.',
                    );
                    return;
                  }
                  final err =
                      await DataSaungLobster.instance.terimaPasokan(p, berat);
                  if (!sheetContext.mounted) return;
                  if (err != null) {
                    await GlassFeedbackDialog.show(
                      sheetContext,
                      isSuccess: false,
                      title: 'Gagal Menerima Panen',
                      message: err,
                    );
                    return;
                  }
                  Navigator.pop(sheetContext);
                  if (context.mounted) {
                    await GlassFeedbackDialog.show(
                      context,
                      isSuccess: true,
                      title: 'Panen Diterima',
                      message:
                          'Timbangan ${berat.toStringAsFixed(1)} kg (${p.kategori}) berhasil diverifikasi & stok gudang otomatis bertambah.',
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: DataSaungLobster.instance,
      builder: (context, _) {
        final data = DataSaungLobster.instance;
        if (data.isLoadingFirestore) {
          return const GlassSkeletonList(itemCount: 4);
        }
        if (data.firestoreError != null) {
          return GlassErrorStateCard(
            message: data.firestoreError!,
            onRetry: data.muatUlangFirestore,
          );
        }

        final daftar = data.cariPasokan(
          kataKunci: kataKunci,
          filterStatus: filterStatus,
        );
        final teksUtama = warnaTeksUtama(context);
        final teksSekunder = warnaTeksSekunder(context);

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => kataKunci = v),
                style: TextStyle(color: teksUtama),
                decoration: glassInputDecoration(
                  context,
                  label: 'Cari mitra, lokasi KBP, atau ukuran...',
                  icon: Icons.search_rounded,
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [null, 'Menunggu', 'Diterima', 'Ditolak'].map((s) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(s ?? 'Semua'),
                      selected: filterStatus == s,
                      onSelected: (_) => setState(() => filterStatus = s),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: RefreshIndicator(
                color: merah,
                onRefresh: data.muatUlangFirestore,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 118),
                  itemCount: daftar.isEmpty
                      ? 2
                      : daftar.length + 1 + (data.hasMoreSupplies ? 1 : 0),
                  itemBuilder: (context, rawIndex) {
                    if (rawIndex == 0) {
                      return const Padding(
                        padding: EdgeInsets.only(bottom: 14),
                        child: KartuKontrolSesiPenerimaan(),
                      );
                    }
                    if (daftar.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 36),
                        child: Center(
                          child: Text(
                            'Belum ada pengajuan panen yang cocok.',
                            style: TextStyle(color: teksSekunder),
                          ),
                        ),
                      );
                    }
                    if (rawIndex - 1 >= daftar.length) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 12),
                        child: OutlinedButton.icon(
                          onPressed: data.muatLebihBanyakPasokan,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: merah,
                            side: BorderSide(
                              color: merah.withValues(alpha: 0.5),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: const Icon(Icons.expand_more_rounded),
                          label: const Text(
                            'Muat Lebih Banyak',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      );
                    }
                    final p = daftar[rawIndex - 1];
                        final warna = p.status == 'Diterima'
                            ? hijau
                            : p.status == 'Ditolak'
                                ? merah
                                : emas;
                        final jarakKm = data.jarakDariGudang(
                          p.latitude,
                          p.longitude,
                        );
                        final menit = data.estimasiMenit(jarakKm);

                        return GlassCard(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(15),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DetailPasokanPage(
                                  pasokan: p,
                                  tampilJarak: true,
                                  isAdmin: true,
                                ),
                              ),
                            );
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (p.fotoProdukUrl != null &&
                                      p.fotoProdukUrl!.isNotEmpty) ...[
                                    AdaptivePhotoView(
                                      source: p.fotoProdukUrl,
                                      width: 54,
                                      height: 54,
                                      fit: BoxFit.cover,
                                      borderRadius: BorderRadius.circular(12),
                                      errorWidget: Container(
                                        width: 54,
                                        height: 54,
                                        color: merah.withValues(alpha: 0.12),
                                        child: const Icon(
                                          Icons.image_outlined,
                                          color: merah,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                  ],
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                p.namaPetani,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: teksUtama,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            badgeStatus(
                                              context,
                                              p.status,
                                              warna,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${p.kategori} • ${p.jumlah} kg • ${p.kondisi}',
                                          style: TextStyle(
                                            color: teksUtama,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.near_me_rounded,
                                    color: merah,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      '${jarakKm.toStringAsFixed(1)} km (±$menit mnt) • ${p.lokasiPetani}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: teksSekunder,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Pencairan: ${p.metodePencairan}${p.rekeningTujuan != null ? ' (${p.rekeningTujuan})' : ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: teksSekunder,
                                  fontSize: 11.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  badgeStatus(
                                    context,
                                    p.siapkanWadah
                                        ? 'Wadah: ${p.jenisWadah}'
                                        : 'Tanpa Wadah',
                                    const Color(0xFF3A86FF),
                                  ),
                                  if (p.status == 'Diterima')
                                    badgeStatus(
                                      context,
                                      p.danaDicairkan
                                          ? 'Dana Cair'
                                          : 'Belum Cair',
                                      p.danaDicairkan ? hijau : emas,
                                    ),
                                  badgeStatus(context, p.tanggal, teksSekunder),
                                ],
                              ),
                              if (p.status == 'Diterima')
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    'Diterima: ${p.beratDiterima} kg (${rupiah(p.totalBayar)})',
                                    style: const TextStyle(
                                      color: hijau,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  if (p.status == 'Menunggu') ...[
                                    ElevatedButton(
                                      onPressed: () =>
                                          _periksaPasokan(context, p),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: hijau,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 8,
                                        ),
                                      ),
                                      child: const Text('ACC & Timbang'),
                                    ),
                                    const SizedBox(width: 8),
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: teksSekunder,
                                        side: BorderSide(
                                          color: teksSekunder.withValues(
                                            alpha: 0.35,
                                          ),
                                        ),
                                      ),
                                      onPressed: () async {
                                        final err = await data.tolakPasokan(p);
                                        if (!context.mounted) return;
                                        await GlassFeedbackDialog.show(
                                          context,
                                          isSuccess: err == null,
                                          title: err == null
                                              ? 'Pengajuan Ditolak'
                                              : 'Gagal Menolak',
                                          message: err ??
                                              'Pengajuan panen dari ${p.namaPetani} telah ditandai ditolak.',
                                        );
                                      },
                                      child: const Text('Tolak'),
                                    ),
                                  ] else if (p.status == 'Diterima' &&
                                      !p.danaDicairkan) ...[
                                    ElevatedButton.icon(
                                      onPressed: () async {
                                        final err = await data
                                            .cairkanDanaPetani(p, true);
                                        if (!context.mounted) return;
                                        await GlassFeedbackDialog.show(
                                          context,
                                          isSuccess: err == null,
                                          title: err == null
                                              ? 'Dana Dicairkan'
                                              : 'Gagal Mencairkan',
                                          message: err ??
                                              'Dana ${rupiah(p.totalBayar)} untuk ${p.namaPetani} telah ditandai cair.',
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: emas,
                                        foregroundColor: Colors.black,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.payments_rounded,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'Cairkan Dana',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  IconButton(
                                    tooltip: 'Hapus Data',
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      color: teksSekunder,
                                      size: 20,
                                    ),
                                    onPressed: () async {
                                      final err = await data.hapusPasokan(p);
                                      if (!context.mounted) return;
                                      await GlassFeedbackDialog.show(
                                        context,
                                        isSuccess: err == null,
                                        title: err == null
                                            ? 'Data Panen Dihapus'
                                            : 'Gagal Menghapus',
                                        message: err ??
                                            'Data setoran panen #PSK-${p.id} telah dihapus dari Firestore.',
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// =====================================================
// 3. KATALOG STOK, UKURAN & HARGA (CRUD PENUH VIA GUI)
// =====================================================
class KatalogAdminPage extends StatelessWidget {
  const KatalogAdminPage({super.key});

  void _konfirmasiHapus(BuildContext context, String kategori) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Hapus Kategori?',
          style: TextStyle(color: warnaTeksUtama(dialogContext)),
        ),
        content: Text(
          'Hapus "$kategori" dari daftar stok dan harga aktif?',
          style: TextStyle(color: warnaTeksSekunder(dialogContext)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Batal',
              style: TextStyle(color: warnaTeksSekunder(dialogContext)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: merah,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final err =
                  await DataSaungLobster.instance.hapusKategori(kategori);
              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              if (context.mounted) {
                await GlassFeedbackDialog.show(
                  context,
                  isSuccess: err == null,
                  title: err == null ? 'Kategori Dihapus' : 'Gagal Menghapus',
                  message: err ??
                      'Kategori "$kategori" berhasil dihapus dari Firestore.',
                );
              }
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: DataSaungLobster.instance,
      builder: (context, _) {
        final data = DataSaungLobster.instance;
        if (data.isLoadingFirestore) {
          return const GlassSkeletonList(itemCount: 4);
        }
        if (data.firestoreError != null) {
          return GlassErrorStateCard(
            message: data.firestoreError!,
            onRetry: data.muatUlangFirestore,
          );
        }

        final teksUtama = warnaTeksUtama(context);
        final teksSekunder = warnaTeksSekunder(context);
        final akhirStr = DateFormat('dd MMM, HH:mm').format(data.akhirSesiStok);

        return RefreshIndicator(
          color: merah,
          onRefresh: data.muatUlangFirestore,
          child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 118),
          children: [
            GlassCard(
              tintColor: merah,
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Persediaan Gudang',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${data.totalStok.toStringAsFixed(1)} kg',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Nilai Aset: ${rupiah(data.totalNilaiStok)}',
                        style:
                            const TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ],
                  ),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.22),
                      foregroundColor: Colors.white,
                    ),
                    tooltip: 'Tambah Ukuran / Kategori',
                    onPressed: () => bukaDialogKategoriAdmin(context),
                    icon: const Icon(Icons.add_rounded, size: 26),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GlassPrimaryButton(
                    label: 'Pos Timbang & QR',
                    icon: Icons.qr_code_2_rounded,
                    warna: merah,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PosTimbangPage(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlassPrimaryButton(
                    label: 'Scan QR Restock',
                    icon: Icons.qr_code_scanner_rounded,
                    warna: hijau,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ScanQrRestockPage(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GlassCard(
              padding: const EdgeInsets.all(14),
              borderRadius: 20,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: emas.withValues(alpha: 0.16),
                      border: Border.all(color: emas.withValues(alpha: 0.45)),
                    ),
                    child: const Icon(
                      Icons.flash_on_rounded,
                      color: emas,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sesi Flash Stock Restoran',
                          style: TextStyle(
                            color: teksUtama,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          'Berakhir: $akhirStr',
                          style: TextStyle(color: teksSekunder, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: merah,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    onPressed: () => bukaDialogAturFlashStock(context),
                    icon: const Icon(Icons.timer_outlined, size: 15),
                    label: const Text(
                      'Atur / Perpanjang',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                judulBagian(context, 'Daftar Ukuran, Stok & Harga'),
                TextButton.icon(
                  onPressed: () => bukaDialogKategoriAdmin(context),
                  icon: const Icon(Icons.add, size: 17, color: merah),
                  label: const Text('Tambah', style: TextStyle(color: merah)),
                ),
              ],
            ),
            ...data.daftarKategori.map((item) {
              final berat = data.stok[item] ?? 0;
              final beli = data.hargaBeli[item] ?? 0;
              final jual = data.hargaJual[item] ?? 0;
              final margin = jual - beli;

              return GlassCard(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(15),
                onTap: () =>
                    bukaDialogKategoriAdmin(context, editKategori: item),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: merah.withValues(alpha: 0.18),
                            border:
                                Border.all(color: merah.withValues(alpha: 0.45)),
                          ),
                          child: const Icon(
                            Icons.inventory_2_outlined,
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
                                item,
                                style: TextStyle(
                                  color: teksUtama,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Stok: ${berat.toStringAsFixed(1)} kg',
                                style: TextStyle(
                                  color: berat > 0 ? hijau : merah,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        badgeStatus(
                          context,
                          '+${rupiah(margin)}',
                          margin >= 0 ? hijau : merah,
                        ),
                      ],
                    ),
                    Divider(
                      height: 22,
                      color: teksSekunder.withValues(alpha: 0.18),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Beli: ${rupiah(beli)}/kg  •  Jual: ${rupiah(jual)}/kg',
                            style: TextStyle(color: teksSekunder, fontSize: 12),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit Stok & Harga',
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: Color(0xFF3A86FF),
                            size: 19,
                          ),
                          onPressed: () => bukaDialogKategoriAdmin(
                            context,
                            editKategori: item,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Hapus Kategori',
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: teksSekunder,
                            size: 19,
                          ),
                          onPressed: () => _konfirmasiHapus(context, item),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
        );
      },
    );
  }
}

// =====================================================
// 4. PESANAN RESTORAN (JARAK + METODE BAYAR + LABA PER ORDER)
// =====================================================
class PesananPage extends StatefulWidget {
  const PesananPage({super.key});

  @override
  State<PesananPage> createState() => _PesananPageState();
}

class _PesananPageState extends State<PesananPage> {
  String kataKunci = '';
  String? filterStatus;
  bool hanyaBelumLunas = false;

  void _konfirmasiHapus(PesananRestoran order) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Hapus Pesanan?',
          style: TextStyle(color: warnaTeksUtama(dialogContext)),
        ),
        content: Text(
          'Hapus pesanan #ORD-${order.id} dari ${order.namaRestoran}? '
          'Jika belum selesai dikirim, stok otomatis kembali ke gudang.',
          style: TextStyle(color: warnaTeksSekunder(dialogContext)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Batal',
              style: TextStyle(color: warnaTeksSekunder(dialogContext)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: merah,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final err = await DataSaungLobster.instance.hapusPesanan(order);
              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              if (mounted) {
                await GlassFeedbackDialog.show(
                  context,
                  isSuccess: err == null,
                  title: err == null ? 'Pesanan Dihapus' : 'Gagal Menghapus',
                  message: err ??
                      'Pesanan #ORD-${order.id} telah dihapus dan stok dikembalikan (jika belum selesai).',
                );
              }
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: DataSaungLobster.instance,
      builder: (context, _) {
        final data = DataSaungLobster.instance;
        if (data.isLoadingFirestore) {
          return const GlassSkeletonList(itemCount: 4);
        }
        if (data.firestoreError != null) {
          return GlassErrorStateCard(
            message: data.firestoreError!,
            onRetry: data.muatUlangFirestore,
          );
        }

        final daftar = data.cariPesanan(
          kataKunci: kataKunci,
          filterStatus: filterStatus,
          hanyaBelumLunas: hanyaBelumLunas,
        );
        final teksUtama = warnaTeksUtama(context);
        final teksSekunder = warnaTeksSekunder(context);

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => kataKunci = v),
                style: TextStyle(color: teksUtama),
                decoration: glassInputDecoration(
                  context,
                  label: 'Cari restoran, alamat KBP, atau ukuran...',
                  icon: Icons.search_rounded,
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  ...[null, 'Disortir', 'Dikirim', 'Selesai'].map((s) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(s ?? 'Semua'),
                        selected: filterStatus == s,
                        onSelected: (_) => setState(() => filterStatus = s),
                      ),
                    );
                  }),
                  FilterChip(
                    label: const Text('Tempo'),
                    selected: hanyaBelumLunas,
                    onSelected: (v) => setState(() => hanyaBelumLunas = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: RefreshIndicator(
                color: merah,
                onRefresh: data.muatUlangFirestore,
                child: daftar.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.symmetric(vertical: 80),
                        children: [
                          Center(
                            child: Text(
                              'Belum ada pesanan yang cocok.',
                              style: TextStyle(color: teksSekunder),
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 118),
                        itemCount: daftar.length + (data.hasMoreOrders ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= daftar.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 6, bottom: 12),
                              child: OutlinedButton.icon(
                                onPressed: data.muatLebihBanyakPesanan,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: merah,
                                  side: BorderSide(
                                    color: merah.withValues(alpha: 0.5),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                ),
                                icon: const Icon(Icons.expand_more_rounded),
                                label: const Text(
                                  'Muat Lebih Banyak',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            );
                          }
                          final o = daftar[index];
                        final warnaKirim = o.statusKirim == 'Selesai'
                            ? hijau
                            : o.statusKirim == 'Dikirim'
                                ? const Color(0xFF3A86FF)
                                : emas;
                        final jarakKm = data.jarakDariGudang(
                          o.latitude,
                          o.longitude,
                        );
                        final menit = data.estimasiMenit(jarakKm);

                        return GlassCard(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(15),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DetailPesananPage(
                                  pesanan: o,
                                  isAdmin: true,
                                ),
                              ),
                            );
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      o.namaRestoran,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: teksUtama,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    rupiah(o.totalHarga),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: merah,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${o.kategori} • ${o.beratKg} kg • ${o.jenisKemasan} • ${o.metodePembayaran.split('(').first.trim()}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: teksUtama,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.near_me_rounded,
                                    color: merah,
                                    size: 13,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '${jarakKm.toStringAsFixed(1)} km (±$menit mnt) • ${o.alamat}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: teksSekunder,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        badgeStatus(
                                          context,
                                          o.statusKirim,
                                          warnaKirim,
                                        ),
                                        badgeStatus(
                                          context,
                                          o.isLunas ? 'Lunas' : 'Tempo',
                                          o.isLunas ? hijau : merah,
                                        ),
                                        if (badgeStatusJatuhTempo(
                                              context,
                                              o.jatuhTempo,
                                              o.isLunas,
                                            ) !=
                                            null)
                                          badgeStatusJatuhTempo(
                                            context,
                                            o.jatuhTempo,
                                            o.isLunas,
                                          )!,
                                        if (o.statusKlaimDoa != 'Tidak Ada')
                                          badgeStatus(
                                            context,
                                            'DoA: ${o.statusKlaimDoa}',
                                            o.statusKlaimDoa == 'Disetujui'
                                                ? hijau
                                                : o.statusKlaimDoa == 'Ditolak'
                                                    ? merah
                                                    : emas,
                                          ),
                                        badgeStatus(
                                          context,
                                          'Laba +${rupiah(o.labaOrder)}',
                                          hijau,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.all(6),
                                    constraints: const BoxConstraints(),
                                    tooltip: 'Edit Pesanan',
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 19,
                                      color: Color(0xFF3A86FF),
                                    ),
                                    onPressed: () => bukaFormPesananAdmin(
                                      context,
                                      editItem: o,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.all(6),
                                    constraints: const BoxConstraints(),
                                    tooltip: 'Hapus Pesanan',
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 19,
                                      color: teksSekunder,
                                    ),
                                    onPressed: () => _konfirmasiHapus(o),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
              ),
            ),
          ],
        );
      },
    );
  }
}