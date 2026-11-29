import 'package:cloud_firestore/cloud_firestore.dart';

class Pasokan {
  final int id;
  final String docId;
  final String? petaniUid;
  final String? sessionId;
  final String? sessionJudul;
  final DateTime? createdAt;
  String namaPetani;
  String kategori;
  double jumlah;
  String kondisi;
  final String tanggal;
  String status; // 'Menunggu', 'Diterima', 'Ditolak'
  double beratDiterima;
  double hargaBeliSaatTerima;
  String? catatan;
  String? fotoProdukUrl;
  bool siapkanWadah;
  String? jenisWadah; // 'Kardus', 'Boks Styrofoam', 'Keranjang Plastik'
  String lokasiPetani;
  double latitude;
  double longitude;
  String metodePencairan; // 'Transfer Bank', 'E-Wallet (DANA / GoPay)', 'Tunai di Lokasi'
  String? rekeningTujuan;
  bool danaDicairkan;
  String? buktiCairUrl;

  Pasokan({
    required this.id,
    String? docId,
    this.petaniUid,
    this.sessionId,
    this.sessionJudul,
    this.createdAt,
    required this.namaPetani,
    required this.kategori,
    required this.jumlah,
    required this.kondisi,
    required this.tanggal,
    this.status = 'Menunggu',
    this.beratDiterima = 0,
    this.hargaBeliSaatTerima = 0,
    this.catatan,
    this.fotoProdukUrl,
    this.siapkanWadah = false,
    this.jenisWadah,
    this.lokasiPetani = 'Kota Baru Parahyangan, Padalarang',
    this.latitude = -6.8542,
    this.longitude = 107.4685,
    this.metodePencairan = 'Transfer Bank',
    this.rekeningTujuan,
    this.danaDicairkan = false,
    this.buktiCairUrl,
  }) : docId = (docId != null && docId.isNotEmpty) ? docId : 'psk_$id';

  double get totalBayar => beratDiterima * hargaBeliSaatTerima;

  factory Pasokan.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return Pasokan.fromMap(doc.id, data);
  }

  factory Pasokan.fromMap(String docId, Map<String, dynamic> data) {
    DateTime? parsedCreated;
    final rawCreated = data['createdAt'];
    if (rawCreated is Timestamp) {
      parsedCreated = rawCreated.toDate();
    } else if (rawCreated is String) {
      parsedCreated = DateTime.tryParse(rawCreated);
    }

    final rawId = (data['id'] as num?)?.toInt();
    final fallbackId = rawId ?? (docId.hashCode.abs() % 90000 + 10000);

    return Pasokan(
      id: fallbackId,
      docId: docId,
      petaniUid: data['petaniUid'] as String?,
      sessionId: data['sessionId'] as String?,
      sessionJudul: data['sessionJudul'] as String?,
      createdAt: parsedCreated,
      namaPetani: (data['namaPetani'] as String?) ?? 'Mitra Panen',
      kategori: (data['kategori'] as String?) ?? 'Lobster 4 Inch',
      jumlah: (data['jumlah'] as num?)?.toDouble() ?? 0,
      kondisi: (data['kondisi'] as String?) ?? 'Segar / Hidup',
      tanggal: (data['tanggal'] as String?) ??
          DateTime.now().toString().substring(0, 10),
      status: (data['status'] as String?) ?? 'Menunggu',
      beratDiterima: (data['beratDiterima'] as num?)?.toDouble() ?? 0,
      hargaBeliSaatTerima:
          (data['hargaBeliSaatTerima'] as num?)?.toDouble() ?? 0,
      catatan: data['catatan'] as String?,
      fotoProdukUrl: data['fotoProdukUrl'] as String?,
      siapkanWadah: data['siapkanWadah'] as bool? ?? false,
      jenisWadah: data['jenisWadah'] as String?,
      lokasiPetani: (data['lokasiPetani'] as String?) ??
          'Kota Baru Parahyangan, Padalarang',
      latitude: (data['latitude'] as num?)?.toDouble() ?? -6.8542,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 107.4685,
      metodePencairan: (data['metodePencairan'] as String?) ?? 'Transfer Bank',
      rekeningTujuan: data['rekeningTujuan'] as String?,
      danaDicairkan: data['danaDicairkan'] as bool? ?? false,
      buktiCairUrl: data['buktiCairUrl'] as String?,
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'id': id,
      'petaniUid': petaniUid,
      'sessionId': sessionId,
      'sessionJudul': sessionJudul,
      'namaPetani': namaPetani,
      'kategori': kategori,
      'jumlah': jumlah,
      'kondisi': kondisi,
      'tanggal': tanggal,
      'status': status,
      'beratDiterima': beratDiterima,
      'hargaBeliSaatTerima': hargaBeliSaatTerima,
      'catatan': catatan,
      'fotoProdukUrl': fotoProdukUrl,
      'siapkanWadah': siapkanWadah,
      'jenisWadah': jenisWadah,
      'lokasiPetani': lokasiPetani,
      'latitude': latitude,
      'longitude': longitude,
      'metodePencairan': metodePencairan,
      'rekeningTujuan': rekeningTujuan,
      'danaDicairkan': danaDicairkan,
      'buktiCairUrl': buktiCairUrl,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
    };
  }

  void perbaruiData({
    required String namaPetaniBaru,
    required String kategoriBaru,
    required double jumlahBaru,
    required String kondisiBaru,
    String? catatanBaru,
    String? fotoBaru,
    bool? siapkanWadahBaru,
    String? jenisWadahBaru,
    String? metodePencairanBaru,
    String? rekeningTujuanBaru,
  }) {
    namaPetani = namaPetaniBaru;
    kategori = kategoriBaru;
    jumlah = jumlahBaru;
    kondisi = kondisiBaru;
    catatan = catatanBaru;
    fotoProdukUrl = (fotoBaru != null && fotoBaru.trim().isNotEmpty)
        ? fotoBaru.trim()
        : null;
    if (siapkanWadahBaru != null) {
      siapkanWadah = siapkanWadahBaru;
      jenisWadah = siapkanWadahBaru ? jenisWadahBaru : null;
    }
    if (metodePencairanBaru != null) {
      metodePencairan = metodePencairanBaru;
    }
    if (rekeningTujuanBaru != null) {
      rekeningTujuan = rekeningTujuanBaru.trim().isEmpty
          ? null
          : rekeningTujuanBaru.trim();
    }
  }
}
