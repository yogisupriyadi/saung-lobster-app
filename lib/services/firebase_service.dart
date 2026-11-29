import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:saunglobster/models/akun_pengguna.dart';
import 'package:saunglobster/state/data_saung_lobster.dart';

class AuthResult {
  final bool isSuccess;
  final bool isDeactivated;
  final String title;
  final String message;
  final AkunPengguna? akun;

  const AuthResult({
    required this.isSuccess,
    this.isDeactivated = false,
    required this.title,
    required this.message,
    this.akun,
  });
}

class SaungFirebaseService {
  SaungFirebaseService._();

  static final SaungFirebaseService instance = SaungFirebaseService._();

  static const String adminEmail = 'admin@saunglobster.com';

  FirebaseAuth get auth => FirebaseAuth.instance;
  FirebaseFirestore get firestore => FirebaseFirestore.instance;

  /// Menahan perpindahan halaman di AuthGate sementara LoginPage memproses
  /// validasi profil (`isActive`) atau menampilkan dialog feedback registrasi.
  final ValueNotifier<bool> sedangProsesAuth = ValueNotifier<bool>(false);

  /// Menyimpan pesan notifikasi jika sesi sebelumnya diputus otomatis
  /// (misalnya karena akun dinonaktifkan saat auto-login).
  String? pendingAuthNoticeTitle;
  String? pendingAuthNoticeMessage;

  Stream<User?> get authStateChanges => auth.authStateChanges();

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get _categoriesRef =>
      firestore.collection('categories');

  DocumentReference<Map<String, dynamic>> get _appConfigRef =>
      firestore.collection('settings').doc('app_config');

  /// Mengisi data awal di Firestore HANYA jika dokumen/koleksi masih kosong.
  Future<void> seedInitialDataIfEmpty() async {
    try {
      // 1. Seed settings/app_config jika belum ada
      final configSnap = await _appConfigRef.get();
      if (!configSnap.exists) {
        final akhirSesi = DateTime.now().add(const Duration(hours: 4));
        await _appConfigRef.set({
          'maxRadiusKm': 50.0,
          'gudangAlamat':
              'Jl. Parahyangan Raya Kav. 12, Kota Baru Parahyangan, Padalarang',
          'gudangKota': 'Bandung Barat',
          'gudangLat': -6.8614,
          'gudangLng': 107.4758,
          'akhirSesiFlashStock': Timestamp.fromDate(akhirSesi),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // 2. Seed koleksi categories jika masih kosong
      final categoriesSnap = await _categoriesRef.limit(1).get();
      if (categoriesSnap.docs.isEmpty) {
        final batch = firestore.batch();
        final initialCategories = <String, Map<String, dynamic>>{
          'lobster_bibit': {
            'nama': 'Lobster Bibit',
            'hargaBeli': 110000.0,
            'hargaJual': 145000.0,
            'stok': 8.0,
            'kuotaSesi': 15.0,
            'urutan': 1,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          'lobster_3_inch': {
            'nama': 'Lobster 3 Inch',
            'hargaBeli': 135000.0,
            'hargaJual': 180000.0,
            'stok': 12.0,
            'kuotaSesi': 20.0,
            'urutan': 2,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          'lobster_4_inch': {
            'nama': 'Lobster 4 Inch',
            'hargaBeli': 160000.0,
            'hargaJual': 215000.0,
            'stok': 15.5,
            'kuotaSesi': 25.0,
            'urutan': 3,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          'lobster_5_inch': {
            'nama': 'Lobster 5 Inch',
            'hargaBeli': 195000.0,
            'hargaJual': 260000.0,
            'stok': 6.0,
            'kuotaSesi': 15.0,
            'urutan': 4,
            'updatedAt': FieldValue.serverTimestamp(),
          },
        };

        initialCategories.forEach((docId, data) {
          batch.set(_categoriesRef.doc(docId), data);
        });

        await batch.commit();
      }
    } catch (e) {
      debugPrint('seedInitialDataIfEmpty skipped/failed: $e');
    }
  }

  /// Mengambil dokumen profil pengguna dari koleksi `users/{uid}`.
  Future<AkunPengguna?> getUserProfile(String uid) async {
    final doc = await _usersRef.doc(uid).get();
    if (!doc.exists) return null;
    return AkunPengguna.fromFirestore(doc);
  }

  /// Menyimpan atau memperbarui profil pengguna di `users/{uid}`.
  Future<void> saveUserProfile(
    AkunPengguna akun, {
    bool isNew = false,
  }) async {
    await _usersRef.doc(akun.id).set(
          akun.toMap(includeCreatedAt: isNew),
          SetOptions(merge: true),
        );
  }

  /// Membangun profil default untuk akun Admin SaungLobster.
  AkunPengguna _buildDefaultAdminProfile(String uid) {
    return AkunPengguna(
      id: uid,
      nama: 'Admin SaungLobster',
      username: 'admin_saung',
      email: adminEmail,
      peran: 'Admin',
      noHp: '081122334455',
      alamat:
          'Jl. Parahyangan Raya Kav. 12, Kota Baru Parahyangan, Padalarang',
      avatarColorIndex: 0,
      titikLokasi: 'Gudang Utama SaungLobster, KBP',
      latitude: -6.8614,
      longitude: 107.4758,
      isActive: true,
      isVerified: true,
      createdAt: DateTime.now(),
    );
  }

  /// Login dengan Email & Password via Firebase Auth + validasi profil Firestore.
  /// Jika login pertama kali memakai `admin@saunglobster.com` dan belum ada di Auth,
  /// akun & profil Admin akan dibuat otomatis.
  Future<AuthResult> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final emailBersih = email.trim().toLowerCase();
    if (emailBersih.isEmpty || !emailBersih.contains('@')) {
      return const AuthResult(
        isSuccess: false,
        title: 'Email Tidak Valid',
        message: 'Masukkan alamat email yang valid untuk masuk.',
      );
    }
    if (password.isEmpty) {
      return const AuthResult(
        isSuccess: false,
        title: 'Password Kosong',
        message: 'Password wajib diisi.',
      );
    }

    UserCredential? credential;
    bool adminBaruDibuat = false;

    try {
      credential = await auth.signInWithEmailAndPassword(
        email: emailBersih,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      // Auto-provisioning akun Admin pertama kali jika belum ada di Firebase Auth
      final isAdminFirstLogin = emailBersih == adminEmail &&
          (e.code == 'user-not-found' || e.code == 'invalid-credential');

      if (isAdminFirstLogin) {
        try {
          credential = await auth.createUserWithEmailAndPassword(
            email: emailBersih,
            password: password,
          );
          adminBaruDibuat = true;
        } on FirebaseAuthException catch (createErr) {
          if (createErr.code == 'email-already-in-use') {
            return const AuthResult(
              isSuccess: false,
              title: 'Gagal Masuk',
              message: 'Email atau password tidak sesuai. Silakan coba lagi.',
            );
          }
          return AuthResult(
            isSuccess: false,
            title: 'Gagal Masuk',
            message: mapAuthErrorMessage(createErr),
          );
        }
      } else {
        return AuthResult(
          isSuccess: false,
          title: 'Gagal Masuk',
          message: mapAuthErrorMessage(e),
        );
      }
    } catch (e) {
      return AuthResult(
        isSuccess: false,
        title: 'Terjadi Kesalahan',
        message: 'Tidak dapat terhubung ke server autentikasi. ($e)',
      );
    }

    final user = credential.user;
    if (user == null) {
      return const AuthResult(
        isSuccess: false,
        title: 'Gagal Masuk',
        message: 'Sesi pengguna tidak ditemukan. Silakan coba kembali.',
      );
    }

    try {
      AkunPengguna? profil = await getUserProfile(user.uid);

      // Pastikan akun Admin selalu memiliki dokumen profil di users/{uid}
      if (profil == null && emailBersih == adminEmail) {
        profil = _buildDefaultAdminProfile(user.uid);
        await saveUserProfile(profil, isNew: true);
      }

      if (profil == null) {
        await auth.signOut();
        DataSaungLobster.instance.setAkunAktif(null);
        return const AuthResult(
          isSuccess: false,
          title: 'Profil Tidak Ditemukan',
          message:
              'Data profil akun belum terdaftar di database. Hubungi Admin SaungLobster.',
        );
      }

      // Cek status aktif akun
      if (!profil.isActive) {
        await auth.signOut();
        DataSaungLobster.instance.setAkunAktif(null);
        return const AuthResult(
          isSuccess: false,
          isDeactivated: true,
          title: 'Akun Dinonaktifkan',
          message:
              'Akun Anda saat ini dinonaktifkan oleh Admin. Silakan hubungi tim SaungLobster untuk informasi lebih lanjut.',
        );
      }

      DataSaungLobster.instance.setAkunAktif(profil);

      // Pastikan data awal Firestore terisi bila aturan hanya mengizinkan setelah login
      await seedInitialDataIfEmpty();

      return AuthResult(
        isSuccess: true,
        title: adminBaruDibuat ? 'Akun Admin Siap' : 'Berhasil Masuk',
        message: adminBaruDibuat
            ? 'Akun Admin SaungLobster berhasil dibuat otomatis dan siap digunakan.'
            : 'Selamat datang kembali, ${profil.nama}!',
        akun: profil,
      );
    } catch (e) {
      await auth.signOut();
      DataSaungLobster.instance.setAkunAktif(null);
      return AuthResult(
        isSuccess: false,
        title: 'Gagal Memuat Profil',
        message: 'Terjadi kendala saat membaca data profil Anda. ($e)',
      );
    }
  }

  /// Pendaftaran akun baru untuk Restoran (Pelanggan) atau Petani (Mitra Panen).
  Future<AuthResult> registerAccount({
    required String nama,
    required String email,
    required String password,
    required String peran,
    required String noHp,
    required String alamat,
    String? username,
    String? titikLokasi,
  }) async {
    final emailBersih = email.trim().toLowerCase();
    final namaBersih = nama.trim();
    final hpBersih = noHp.trim();
    final alamatBersih = alamat.trim();

    if (namaBersih.isEmpty || hpBersih.isEmpty || alamatBersih.isEmpty) {
      return const AuthResult(
        isSuccess: false,
        title: 'Data Belum Lengkap',
        message: 'Mohon lengkapi nama, nomor WhatsApp, dan alamat.',
      );
    }
    if (!emailBersih.contains('@')) {
      return const AuthResult(
        isSuccess: false,
        title: 'Email Tidak Valid',
        message: 'Format alamat email tidak valid.',
      );
    }
    if (password.length < 6) {
      return const AuthResult(
        isSuccess: false,
        title: 'Password Terlalu Pendek',
        message: 'Password minimal harus terdiri dari 6 karakter.',
      );
    }

    try {
      final credential = await auth.createUserWithEmailAndPassword(
        email: emailBersih,
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        return const AuthResult(
          isSuccess: false,
          title: 'Pendaftaran Gagal',
          message: 'Gagal membuat akun autentikasi. Silakan coba lagi.',
        );
      }

      final defaultUser = namaBersih
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'^_+|_+$'), '');
      final usernameFinal = (username != null && username.trim().isNotEmpty)
          ? username.trim().toLowerCase().replaceAll('@', '')
          : (defaultUser.isEmpty ? 'user_saung' : defaultUser);

      final akunBaru = AkunPengguna(
        id: user.uid,
        nama: namaBersih,
        username: usernameFinal,
        email: emailBersih,
        peran: peran,
        noHp: hpBersih,
        alamat: alamatBersih,
        avatarColorIndex: peran == 'Petani' ? 1 : 2,
        titikLokasi: (titikLokasi != null && titikLokasi.trim().isNotEmpty)
            ? titikLokasi.trim()
            : alamatBersih,
        latitude: -6.8630,
        longitude: 107.4720,
        isActive: true,
        createdAt: DateTime.now(),
      );

      await saveUserProfile(akunBaru, isNew: true);
      await user.updateDisplayName(namaBersih);

      DataSaungLobster.instance.setAkunAktif(akunBaru);
      await seedInitialDataIfEmpty();

      final labelPeran =
          peran == 'Petani' ? 'Mitra Panen (Petani)' : 'Pelanggan (Restoran)';

      return AuthResult(
        isSuccess: true,
        title: 'Pendaftaran Berhasil',
        message:
            'Akun $labelPeran untuk $namaBersih telah terdaftar dan siap digunakan.',
        akun: akunBaru,
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        isSuccess: false,
        title: 'Pendaftaran Gagal',
        message: mapAuthErrorMessage(e),
      );
    } catch (e) {
      return AuthResult(
        isSuccess: false,
        title: 'Terjadi Kesalahan',
        message: 'Gagal menyelesaikan pendaftaran akun. ($e)',
      );
    }
  }

  /// Mengirim tautan reset password via Firebase Auth.
  Future<AuthResult> sendPasswordResetEmail(String email) async {
    final emailBersih = email.trim().toLowerCase();
    if (emailBersih.isEmpty || !emailBersih.contains('@')) {
      return const AuthResult(
        isSuccess: false,
        title: 'Email Tidak Valid',
        message: 'Masukkan alamat email terdaftar yang valid.',
      );
    }

    try {
      await auth.sendPasswordResetEmail(email: emailBersih);
      return AuthResult(
        isSuccess: true,
        title: 'Tautan Reset Terkirim',
        message:
            'Instruksi reset password telah dikirim ke $emailBersih. Silakan periksa kotak masuk atau folder spam Anda.',
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        isSuccess: false,
        title: 'Gagal Mengirim Reset',
        message: mapAuthErrorMessage(e),
      );
    } catch (e) {
      return AuthResult(
        isSuccess: false,
        title: 'Terjadi Kesalahan',
        message: 'Tidak dapat mengirim email reset password. ($e)',
      );
    }
  }

  /// Memuat profil untuk user yang sudah login otomatis di AuthGate.
  /// Jika `isActive == false`, memaksa signOut dan menyimpan notice.
  Future<AkunPengguna?> loadActiveSessionProfile(User user) async {
    AkunPengguna? profil = await getUserProfile(user.uid);

    if (profil == null && (user.email?.toLowerCase() == adminEmail)) {
      profil = _buildDefaultAdminProfile(user.uid);
      await saveUserProfile(profil, isNew: true);
    }

    if (profil == null) {
      pendingAuthNoticeTitle = 'Profil Tidak Ditemukan';
      pendingAuthNoticeMessage =
          'Data profil akun tidak ditemukan. Silakan masuk ulang atau hubungi Admin.';
      await signOut();
      return null;
    }

    if (!profil.isActive) {
      pendingAuthNoticeTitle = 'Akun Dinonaktifkan';
      pendingAuthNoticeMessage =
          'Akun Anda saat ini dinonaktifkan oleh Admin. Silakan hubungi tim SaungLobster.';
      await signOut();
      return null;
    }

    DataSaungLobster.instance.setAkunAktif(profil);
    return profil;
  }

  Future<void> signOut() async {
    DataSaungLobster.instance.setAkunAktif(null);
    await auth.signOut();
  }

  String mapAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan oleh sistem.';
      case 'user-not-found':
        return 'Akun dengan email tersebut belum terdaftar.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password tidak sesuai. Silakan periksa kembali.';
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar. Silakan masuk atau gunakan email lain.';
      case 'weak-password':
        return 'Password terlalu lemah. Gunakan minimal 6 karakter.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Silakan tunggu beberapa saat lalu coba lagi.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan Anda dan coba lagi.';
      case 'operation-not-allowed':
        return 'Metode login Email/Password belum diaktifkan di Firebase Console.';
      default:
        return e.message ?? 'Terjadi kesalahan autentikasi (${e.code}).';
    }
  }
}
