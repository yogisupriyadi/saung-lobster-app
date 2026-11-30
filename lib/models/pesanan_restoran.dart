import 'package:cloud_firestore/cloud_firestore.dart';

class PesananRestoran {
  final int id;
  final String docId;
  final String? restoranUid;
  final DateTime? createdAt;
  String namaRestoran;
  String noHp;
  String alamat;
  String kategori;
  double beratKg;
  double hargaJualPerKg;
  double hargaBeliModalPerKg; // HPP saat order dibuat untuk hitung laba akurat
  final String tanggal;
  String statusKirim; // 'Disortir', 'Dikirim', 'Selesai'
  bool isLunas;
  String? catatan;
  String kondisiOrder; // 'Lobster Hidup' atau 'Segar Dingin'
  String jenisKemasan; // 'Kardus', 'Boks Styrofoam', 'Keranjang Plastik'
  double biayaKemasan;
  bool garansiHidup;
  String metodePembayaran; // 'Transfer Bank', 'QRIS', 'COD (Tunai)', 'Tempo 7 Hari'
  double latitude;
  double longitude;
  String? buktiBayarUrl;
  DateTime? jatuhTempo;
  DateTime? konfirmasiTerimaAt;
  double? beratMatiKg;
  String? catatanDoa;
  String? fotoDoaUrl;
  String statusKlaimDoa; // 'Tidak Ada' | 'Diajukan' | 'Disetujui' | 'Ditolak'

  PesananRestoran({
    required this.id,
    String? docId,
    this.restoranUid,
    this.createdAt,
    required this.namaRestoran,
    required this.noHp,
    required this.alamat,
    required this.kategori,
    required this.beratKg,
    required this.hargaJualPerKg,
    this.hargaBeliModalPerKg = 0,
    required this.tanggal,
    this.statusKirim = 'Disortir',
    this.isLunas = false,
    this.catatan,
    this.kondisiOrder = 'Lobster Hidup',
    this.jenisKemasan = 'Kardus',
    this.biayaKemasan = 0,
    this.garansiHidup = true,
    this.metodePembayaran = 'Transfer Bank (BCA / Mandiri)',
    this.latitude = -6.8588,
    this.longitude = 107.4792,
    this.buktiBayarUrl,
    this.jatuhTempo,
    this.konfirmasiTerimaAt,
    this.beratMatiKg,
    this.catatanDoa,
    this.fotoDoaUrl,
    this.statusKlaimDoa = 'Tidak Ada',
  }) : docId = (docId != null && docId.isNotEmpty) ? docId : 'ord_$id';

  double get subtotalProduk => beratKg * hargaJualPerKg;

  double get modalProduk => beratKg * hargaBeliModalPerKg;

  /// Keuntungan (margin jual - modal HPP) dari produk terjual
  double get labaOrder => subtotalProduk - modalProduk;

  double get totalHarga => subtotalProduk + biayaKemasan;

  factory PesananRestoran.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return PesananRestoran.fromMap(doc.id, data);
  }

  factory PesananRestoran.fromMap(String docId, Map<String, dynamic> data) {
    DateTime? parseOptDate(dynamic raw) {
      if (raw is Timestamp) return raw.toDate();
      if (raw is String) return DateTime.tryParse(raw);
      return null;
    }

    final parsedCreated = parseOptDate(data['createdAt']);

    final rawId = (data['id'] as num?)?.toInt();
    final fallbackId = rawId ?? (docId.hashCode.abs() % 90000 + 10000);

    return PesananRestoran(
      id: fallbackId,
      docId: docId,
      restoranUid: data['restoranUid'] as String?,
      createdAt: parsedCreated,
      namaRestoran: (data['namaRestoran'] as String?) ?? 'Pelanggan Restoran',
      noHp: (data['noHp'] as String?) ?? '-',
      alamat: (data['alamat'] as String?) ?? '-',
      kategori: (data['kategori'] as String?) ?? 'Lobster 4 Inch',
      beratKg: (data['beratKg'] as num?)?.toDouble() ?? 0,
      hargaJualPerKg: (data['hargaJualPerKg'] as num?)?.toDouble() ?? 0,
      hargaBeliModalPerKg:
          (data['hargaBeliModalPerKg'] as num?)?.toDouble() ?? 0,
      tanggal: (data['tanggal'] as String?) ??
          DateTime.now().toString().substring(0, 10),
      statusKirim: (data['statusKirim'] as String?) ?? 'Disortir',
      isLunas: data['isLunas'] as bool? ?? false,
      catatan: data['catatan'] as String?,
      kondisiOrder: (data['kondisiOrder'] as String?) ?? 'Lobster Hidup',
      jenisKemasan: (data['jenisKemasan'] as String?) ?? 'Kardus',
      biayaKemasan: (data['biayaKemasan'] as num?)?.toDouble() ?? 0,
      garansiHidup: data['garansiHidup'] as bool? ?? true,
      metodePembayaran: (data['metodePembayaran'] as String?) ??
          'Transfer Bank (BCA / Mandiri)',
      latitude: (data['latitude'] as num?)?.toDouble() ?? -6.8588,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 107.4792,
      buktiBayarUrl: data['buktiBayarUrl'] as String?,
      jatuhTempo: parseOptDate(data['jatuhTempo']),
      konfirmasiTerimaAt: parseOptDate(data['konfirmasiTerimaAt']),
      beratMatiKg: (data['beratMatiKg'] as num?)?.toDouble(),
      catatanDoa: data['catatanDoa'] as String?,
      fotoDoaUrl: data['fotoDoaUrl'] as String?,
      statusKlaimDoa: (data['statusKlaimDoa'] as String?) ?? 'Tidak Ada',
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'id': id,
      'restoranUid': restoranUid,
      'namaRestoran': namaRestoran,
      'noHp': noHp,
      'alamat': alamat,
      'kategori': kategori,
      'beratKg': beratKg,
      'hargaJualPerKg': hargaJualPerKg,
      'hargaBeliModalPerKg': hargaBeliModalPerKg,
      'tanggal': tanggal,
      'statusKirim': statusKirim,
      'isLunas': isLunas,
      'catatan': catatan,
      'kondisiOrder': kondisiOrder,
      'jenisKemasan': jenisKemasan,
      'biayaKemasan': biayaKemasan,
      'garansiHidup': garansiHidup,
      'metodePembayaran': metodePembayaran,
      'latitude': latitude,
      'longitude': longitude,
      'buktiBayarUrl': buktiBayarUrl,
      'jatuhTempo': jatuhTempo != null ? Timestamp.fromDate(jatuhTempo!) : null,
      'konfirmasiTerimaAt': konfirmasiTerimaAt != null
          ? Timestamp.fromDate(konfirmasiTerimaAt!)
          : null,
      'beratMatiKg': beratMatiKg,
      'catatanDoa': catatanDoa,
      'fotoDoaUrl': fotoDoaUrl,
      'statusKlaimDoa': statusKlaimDoa,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
    };
  }

  void perbaruiData({
    required String namaRestoranBaru,
    required String noHpBaru,
    required String alamatBaru,
    required String kategoriBaru,
    required double beratKgBaru,
    required double hargaJualBaru,
    double? hargaBeliModalBaru,
    String? catatanBaru,
    String? kondisiBaru,
    String? kemasanBaru,
    double? biayaKemasanBaru,
    bool? garansiBaru,
    String? metodePembayaranBaru,
  }) {
    namaRestoran = namaRestoranBaru;
    noHp = noHpBaru;
    alamat = alamatBaru;
    kategori = kategoriBaru;
    beratKg = beratKgBaru;
    hargaJualPerKg = hargaJualBaru;
    if (hargaBeliModalBaru != null) hargaBeliModalPerKg = hargaBeliModalBaru;
    catatan = catatanBaru;
    if (kondisiBaru != null) kondisiOrder = kondisiBaru;
    if (kemasanBaru != null) jenisKemasan = kemasanBaru;
    if (biayaKemasanBaru != null) biayaKemasan = biayaKemasanBaru;
    if (garansiBaru != null) garansiHidup = garansiBaru;
    if (metodePembayaranBaru != null) metodePembayaran = metodePembayaranBaru;
  }
}
