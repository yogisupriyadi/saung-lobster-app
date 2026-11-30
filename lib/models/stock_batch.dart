import 'package:cloud_firestore/cloud_firestore.dart';

class StockBatch {
  static const String statusLabelDicetak = 'Label Dicetak';
  static const String statusMasukStok = 'Masuk Stok';
  static const String statusTerjual = 'Terjual';

  final String id;
  final String batchCode;
  final String? supplyId;
  final String? petaniUid;
  final String namaPetani;
  final String kotaAsal;
  final String kategoriId;
  final String namaKategori;
  final double beratKg;
  final String catatanQc;
  final String status;
  final DateTime tanggalTimbang;
  final DateTime? restockedAt;
  final String? restockedBy;

  const StockBatch({
    required this.id,
    required this.batchCode,
    this.supplyId,
    this.petaniUid,
    required this.namaPetani,
    required this.kotaAsal,
    required this.kategoriId,
    required this.namaKategori,
    required this.beratKg,
    required this.catatanQc,
    required this.status,
    required this.tanggalTimbang,
    this.restockedAt,
    this.restockedBy,
  });

  String get qrPayload => 'SAUNGLOBSTER_BATCH:$id';

  bool get bisaDirestock => status == statusLabelDicetak;

  StockBatch copyWith({
    String? id,
    String? batchCode,
    String? supplyId,
    String? petaniUid,
    String? namaPetani,
    String? kotaAsal,
    String? kategoriId,
    String? namaKategori,
    double? beratKg,
    String? catatanQc,
    String? status,
    DateTime? tanggalTimbang,
    DateTime? restockedAt,
    String? restockedBy,
  }) {
    return StockBatch(
      id: id ?? this.id,
      batchCode: batchCode ?? this.batchCode,
      supplyId: supplyId ?? this.supplyId,
      petaniUid: petaniUid ?? this.petaniUid,
      namaPetani: namaPetani ?? this.namaPetani,
      kotaAsal: kotaAsal ?? this.kotaAsal,
      kategoriId: kategoriId ?? this.kategoriId,
      namaKategori: namaKategori ?? this.namaKategori,
      beratKg: beratKg ?? this.beratKg,
      catatanQc: catatanQc ?? this.catatanQc,
      status: status ?? this.status,
      tanggalTimbang: tanggalTimbang ?? this.tanggalTimbang,
      restockedAt: restockedAt ?? this.restockedAt,
      restockedBy: restockedBy ?? this.restockedBy,
    );
  }

  static DateTime _parseDate(dynamic raw, {DateTime? fallback}) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) {
      return DateTime.tryParse(raw) ?? fallback ?? DateTime.now();
    }
    return fallback ?? DateTime.now();
  }

  static DateTime? _parseNullableDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  factory StockBatch.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return StockBatch.fromMap(data, id: doc.id);
  }

  factory StockBatch.fromMap(
    Map<String, dynamic> data, {
    required String id,
  }) {
    return StockBatch(
      id: id,
      batchCode: (data['batchCode'] as String?) ?? 'SLB-$id',
      supplyId: data['supplyId'] as String?,
      petaniUid: data['petaniUid'] as String?,
      namaPetani: (data['namaPetani'] as String?) ?? 'Mitra Panen',
      kotaAsal: (data['kotaAsal'] as String?) ?? 'Bandung Barat',
      kategoriId: (data['kategoriId'] as String?) ?? '',
      namaKategori: (data['namaKategori'] as String?) ?? '-',
      beratKg: (data['beratKg'] as num?)?.toDouble() ?? 0.0,
      catatanQc: (data['catatanQc'] as String?) ?? 'Lolos QC Gudang',
      status: (data['status'] as String?) ?? statusLabelDicetak,
      tanggalTimbang: _parseDate(data['tanggalTimbang']),
      restockedAt: _parseNullableDate(data['restockedAt']),
      restockedBy: data['restockedBy'] as String?,
    );
  }

  Map<String, dynamic> toFirestoreCreateMap() {
    return {
      'batchCode': batchCode,
      'supplyId': supplyId,
      'petaniUid': petaniUid,
      'namaPetani': namaPetani,
      'kotaAsal': kotaAsal,
      'kategoriId': kategoriId,
      'namaKategori': namaKategori,
      'beratKg': beratKg,
      'catatanQc': catatanQc,
      'status': status,
      'tanggalTimbang': FieldValue.serverTimestamp(),
      'restockedAt': null,
      'restockedBy': null,
    };
  }
}
