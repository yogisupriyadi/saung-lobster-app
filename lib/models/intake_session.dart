import 'package:cloud_firestore/cloud_firestore.dart';

class IntakeSession {
  final String id;
  final String judul;
  final String lokasi;
  final double latitude;
  final double longitude;
  final double targetKuotaKg;
  final double terisiKg;
  final double danaTampung;
  final String status; // 'Aktif' | 'Penuh' | 'Tutup'
  final DateTime bukaHingga;
  final DateTime createdAt;

  const IntakeSession({
    required this.id,
    required this.judul,
    required this.lokasi,
    required this.latitude,
    required this.longitude,
    required this.targetKuotaKg,
    required this.terisiKg,
    required this.danaTampung,
    required this.status,
    required this.bukaHingga,
    required this.createdAt,
  });

  double get sisaKuotaKg =>
      (targetKuotaKg - terisiKg).clamp(0.0, double.infinity);

  double get rasioTerisi =>
      targetKuotaKg <= 0 ? 0.0 : (terisiKg / targetKuotaKg).clamp(0.0, 1.0);

  bool get sudahLewatWaktu => DateTime.now().isAfter(bukaHingga);

  bool get masihAktif =>
      status == 'Aktif' && !sudahLewatWaktu && terisiKg < targetKuotaKg;

  factory IntakeSession.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return IntakeSession.fromMap(doc.id, data);
  }

  factory IntakeSession.fromMap(String id, Map<String, dynamic> data) {
    DateTime parseDate(dynamic raw, DateTime fallback) {
      if (raw is Timestamp) return raw.toDate();
      if (raw is String) return DateTime.tryParse(raw) ?? fallback;
      return fallback;
    }

    return IntakeSession(
      id: id,
      judul: (data['judul'] as String?) ?? 'Sesi Penerimaan Panen',
      lokasi: (data['lokasi'] as String?) ??
          'Gudang Utama SaungLobster, Kota Baru Parahyangan',
      latitude: (data['latitude'] as num?)?.toDouble() ?? -6.8614,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 107.4758,
      targetKuotaKg: (data['targetKuotaKg'] as num?)?.toDouble() ?? 50.0,
      terisiKg: (data['terisiKg'] as num?)?.toDouble() ?? 0.0,
      danaTampung: (data['danaTampung'] as num?)?.toDouble() ?? 0.0,
      status: (data['status'] as String?) ?? 'Aktif',
      bukaHingga: parseDate(
        data['bukaHingga'],
        DateTime.now().add(const Duration(hours: 12)),
      ),
      createdAt: parseDate(data['createdAt'], DateTime.now()),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'judul': judul,
      'lokasi': lokasi,
      'latitude': latitude,
      'longitude': longitude,
      'targetKuotaKg': targetKuotaKg,
      'terisiKg': terisiKg,
      'danaTampung': danaTampung,
      'status': status,
      'bukaHingga': Timestamp.fromDate(bukaHingga),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
