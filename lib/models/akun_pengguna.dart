import 'package:cloud_firestore/cloud_firestore.dart';

class AkunPengguna {
  final String id;
  String nama;
  String username;
  final String email;
  String password;
  final String peran; // 'Admin', 'Petani', 'Restoran'
  String noHp;
  String alamat;
  String? photoUrl;
  int avatarColorIndex;
  String titikLokasi;
  String kota;
  double latitude;
  double longitude;
  bool isActive;
  bool isVerified;
  DateTime? createdAt;
  String? fcmToken;

  AkunPengguna({
    required this.id,
    required this.nama,
    required this.username,
    required this.email,
    this.password = '',
    required this.peran,
    required this.noHp,
    required this.alamat,
    this.photoUrl,
    this.avatarColorIndex = 0,
    this.titikLokasi = 'Bandung, Jawa Barat',
    this.kota = 'Bandung Barat',
    this.latitude = -6.9175,
    this.longitude = 107.6191,
    this.isActive = true,
    this.isVerified = false,
    this.createdAt,
    this.fcmToken,
  });

  factory AkunPengguna.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return AkunPengguna.fromMap(doc.id, data);
  }

  factory AkunPengguna.fromMap(String uid, Map<String, dynamic> data) {
    DateTime? parsedCreatedAt;
    final rawCreated = data['createdAt'];
    if (rawCreated is Timestamp) {
      parsedCreatedAt = rawCreated.toDate();
    } else if (rawCreated is String) {
      parsedCreatedAt = DateTime.tryParse(rawCreated);
    }

    return AkunPengguna(
      id: (data['uid'] as String?)?.isNotEmpty == true
          ? data['uid'] as String
          : uid,
      nama: (data['nama'] as String?) ?? 'Pengguna SaungLobster',
      username: (data['username'] as String?) ?? 'user_saung',
      email: (data['email'] as String?) ?? '',
      peran: (data['peran'] as String?) ?? 'Restoran',
      noHp: (data['noHp'] as String?) ?? '-',
      alamat: (data['alamat'] as String?) ?? '-',
      photoUrl: data['photoUrl'] as String?,
      avatarColorIndex: (data['avatarColorIndex'] as num?)?.toInt() ?? 0,
      titikLokasi: (data['titikLokasi'] as String?) ?? 'Kota Baru Parahyangan',
      kota: (data['kota'] as String?) ?? 'Bandung Barat',
      latitude: (data['latitude'] as num?)?.toDouble() ?? -6.8614,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 107.4758,
      isActive: data['isActive'] as bool? ?? true,
      isVerified: data['isVerified'] as bool? ??
          ((data['peran'] as String?) == 'Admin'),
      createdAt: parsedCreatedAt,
      fcmToken: data['fcmToken'] as String?,
    );
  }

  Map<String, dynamic> toMap({bool includeCreatedAt = false}) {
    return {
      'uid': id,
      'nama': nama,
      'username': username,
      'email': email,
      'peran': peran,
      'noHp': noHp,
      'alamat': alamat,
      'photoUrl': photoUrl,
      'avatarColorIndex': avatarColorIndex,
      'titikLokasi': titikLokasi,
      'kota': kota,
      'latitude': latitude,
      'longitude': longitude,
      'isActive': isActive,
      'isVerified': isVerified,
      if (fcmToken != null) 'fcmToken': fcmToken,
      if (includeCreatedAt)
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
    };
  }

  String get inisial {
    final bagian = nama.trim().split(RegExp(r'\s+'));
    if (bagian.isEmpty || bagian.first.isEmpty) return 'SL';
    if (bagian.length == 1) return bagian.first.substring(0, 1).toUpperCase();
    return (bagian[0][0] + bagian[1][0]).toUpperCase();
  }

  void perbaruiProfil({
    required String namaBaru,
    required String usernameBaru,
    required String noHpBaru,
    required String alamatBaru,
    required String titikLokasiBaru,
    String? kotaBaru,
    required double latBaru,
    required double lngBaru,
    required int avatarColorBaru,
    String? photoUrlBaru,
    String? passwordBaru,
  }) {
    nama = namaBaru;
    username = usernameBaru;
    noHp = noHpBaru;
    alamat = alamatBaru;
    titikLokasi = titikLokasiBaru;
    if (kotaBaru != null && kotaBaru.trim().isNotEmpty) {
      kota = kotaBaru.trim();
    }
    latitude = latBaru;
    longitude = lngBaru;
    avatarColorIndex = avatarColorBaru;
    photoUrl = (photoUrlBaru != null && photoUrlBaru.trim().isNotEmpty)
        ? photoUrlBaru.trim()
        : null;
    if (passwordBaru != null && passwordBaru.trim().isNotEmpty) {
      password = passwordBaru.trim();
    }
  }
}
