import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:saunglobster/services/firebase_service.dart';
import 'package:saunglobster/widgets/komponen_ui.dart';

enum _ModeAuth { masuk, daftarPelanggan, daftarMitra }

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  _ModeAuth _mode = _ModeAuth.masuk;
  bool _tampilPassword = false;
  bool _sedangMemproses = false;

  final _namaCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _hpCtrl = TextEditingController();
  final _alamatCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cekNotifikasiTertunda();
  }

  void _cekNotifikasiTertunda() {
    final service = SaungFirebaseService.instance;
    final title = service.pendingAuthNoticeTitle;
    final message = service.pendingAuthNoticeMessage;
    if (title != null && message != null) {
      service.pendingAuthNoticeTitle = null;
      service.pendingAuthNoticeMessage = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        GlassFeedbackDialog.show(
          context,
          isSuccess: false,
          title: title,
          message: message,
        );
      });
    }
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _hpCtrl.dispose();
    _alamatCtrl.dispose();
    super.dispose();
  }

  void _pindahMode(_ModeAuth modeBaru) {
    if (_sedangMemproses) return;
    setState(() => _mode = modeBaru);
  }

  Future<void> _submit() async {
    if (_sedangMemproses) return;

    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (email.isEmpty || password.isEmpty) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Data Belum Lengkap',
        message: 'Email dan password wajib diisi.',
      );
      return;
    }

    if (_mode != _ModeAuth.masuk) {
      if (_namaCtrl.text.trim().isEmpty ||
          _hpCtrl.text.trim().isEmpty ||
          _alamatCtrl.text.trim().isEmpty) {
        await GlassFeedbackDialog.show(
          context,
          isSuccess: false,
          title: 'Data Belum Lengkap',
          message: 'Mohon lengkapi nama, nomor WhatsApp, dan alamat.',
        );
        return;
      }
    }

    setState(() => _sedangMemproses = true);
    final service = SaungFirebaseService.instance;
    service.sedangProsesAuth.value = true;

    try {
      if (_mode == _ModeAuth.masuk) {
        final result = await service.signInWithEmailAndPassword(
          email: email,
          password: password,
        );

        if (!mounted) {
          service.sedangProsesAuth.value = false;
          return;
        }

        setState(() => _sedangMemproses = false);

        if (!result.isSuccess) {
          service.sedangProsesAuth.value = false;
          await GlassFeedbackDialog.show(
            context,
            isSuccess: false,
            title: result.title,
            message: result.message,
          );
          return;
        }

        // Lepaskan penahanan agar AuthGate langsung mengarahkan ke DashboardPage
        service.sedangProsesAuth.value = false;
      } else {
        final peranTarget =
            _mode == _ModeAuth.daftarPelanggan ? 'Restoran' : 'Petani';

        final result = await service.registerAccount(
          nama: _namaCtrl.text,
          email: email,
          password: password,
          peran: peranTarget,
          noHp: _hpCtrl.text,
          alamat: _alamatCtrl.text,
        );

        if (!mounted) {
          service.sedangProsesAuth.value = false;
          return;
        }

        setState(() => _sedangMemproses = false);

        if (!result.isSuccess) {
          service.sedangProsesAuth.value = false;
          await GlassFeedbackDialog.show(
            context,
            isSuccess: false,
            title: result.title,
            message: result.message,
          );
          return;
        }

        // Tampilkan animasi dialog sukses sebelum AuthGate berpindah ke DashboardPage
        await GlassFeedbackDialog.show(
          context,
          isSuccess: true,
          title: result.title,
          message: result.message,
          buttonLabel: 'Lanjut ke Beranda',
          autoCloseAfter: const Duration(milliseconds: 1600),
        );

        service.sedangProsesAuth.value = false;
      }
    } catch (e) {
      service.sedangProsesAuth.value = false;
      if (!mounted) return;
      setState(() => _sedangMemproses = false);
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Terjadi Kesalahan',
        message: 'Tidak dapat memproses permintaan Anda. ($e)',
      );
    }
  }

  Future<void> _bukaDialogLupaPassword() async {
    final resetEmailCtrl = TextEditingController(text: _emailCtrl.text.trim());
    bool sedangKirim = false;

    final AuthResult? hasil = await showGeneralDialog<AuthResult>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Lupa Password',
      barrierColor: Colors.black.withValues(alpha: 0.55),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (dialogContext, _, _) {
        return StatefulBuilder(
          builder: (innerContext, setDialogState) {
            final dark = isTemaGelap(innerContext);
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  24,
                  24,
                  24,
                  MediaQuery.of(innerContext).viewInsets.bottom + 24,
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 380),
                        padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: dark
                                ? [
                                    const Color(0xFF281217)
                                        .withValues(alpha: 0.92),
                                    const Color(0xFF14090C)
                                        .withValues(alpha: 0.95),
                                  ]
                                : [
                                    Colors.white.withValues(alpha: 0.95),
                                    const Color(0xFFFFF2F4)
                                        .withValues(alpha: 0.94),
                                  ],
                          ),
                          border: Border.all(
                            color: dark
                                ? Colors.white.withValues(alpha: 0.22)
                                : merah.withValues(alpha: 0.24),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: merah.withValues(alpha: 0.16),
                                    border: Border.all(
                                      color: merah.withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.lock_reset_rounded,
                                    color: merah,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Reset Password',
                                    style: TextStyle(
                                      color: warnaTeksUtama(innerContext),
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: sedangKirim
                                      ? null
                                      : () => Navigator.of(dialogContext).pop(),
                                  icon: Icon(
                                    Icons.close_rounded,
                                    color: warnaTeksSekunder(innerContext),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Masukkan email akun SaungLobster Anda. Kami akan mengirimkan tautan untuk mengatur ulang password.',
                              style: TextStyle(
                                color: warnaTeksSekunder(innerContext),
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: resetEmailCtrl,
                              enabled: !sedangKirim,
                              keyboardType: TextInputType.emailAddress,
                              style: TextStyle(
                                color: warnaTeksUtama(innerContext),
                              ),
                              decoration: glassInputDecoration(
                                innerContext,
                                label: 'Email Terdaftar',
                                hint: 'nama@saunglobster.com',
                                icon: Icons.email_outlined,
                              ),
                            ),
                            const SizedBox(height: 20),
                            GlassPrimaryButton(
                              label: 'Kirim Tautan Reset',
                              icon: Icons.send_rounded,
                              isLoading: sedangKirim,
                              onPressed: sedangKirim
                                  ? null
                                  : () async {
                                      setDialogState(() => sedangKirim = true);
                                      final res = await SaungFirebaseService.instance
                                          .sendPasswordResetEmail(
                                        resetEmailCtrl.text,
                                      );
                                      if (!dialogContext.mounted) return;
                                      Navigator.of(dialogContext).pop(res);
                                    },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
      transitionBuilder: (context, anim, _, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(
              CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
    );

    resetEmailCtrl.dispose();

    if (hasil != null && mounted) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: hasil.isSuccess,
        title: hasil.title,
        message: hasil.message,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = isTemaGelap(context);
    final isMasuk = _mode == _ModeAuth.masuk;
    final isMitra = _mode == _ModeAuth.daftarMitra;

    final String judulForm = isMasuk
        ? 'Selamat Datang'
        : isMitra
            ? 'Daftar Mitra Panen'
            : 'Buat Akun Pelanggan';

    final String subjudulForm = isMasuk
        ? 'Masuk ke akun SaungLobster Anda'
        : isMitra
            ? 'Setor hasil budidaya lobster langsung ke SaungLobster'
            : 'Pesan lobster air tawar segar untuk kebutuhan usaha Anda';

    return Scaffold(
      body: LiquidBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFFFF9F5),
                      border: Border.all(
                        color: dark
                            ? Colors.white.withValues(alpha: 0.45)
                            : merah.withValues(alpha: 0.30),
                        width: 1.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: merah.withValues(alpha: dark ? 0.42 : 0.24),
                          blurRadius: 26,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/logo_saung_lobster.jpeg',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'SAUNG LOBSTER',
                    style: TextStyle(
                      color: warnaTeksUtama(context),
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Freshwater Lobster Supplier • EST 2021',
                    style: TextStyle(
                      color: warnaTeksSekunder(context),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 26),
                  GlassCard(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
                    borderRadius: 28,
                    blur: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!isMasuk) ...[
                          Align(
                            alignment: Alignment.centerLeft,
                            child: GestureDetector(
                              onTap: () => _pindahMode(_ModeAuth.masuk),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    size: 14,
                                    color: warnaTeksSekunder(context),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Kembali ke Masuk',
                                    style: TextStyle(
                                      color: warnaTeksSekunder(context),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const SizedBox(width: 38),
                            Expanded(
                              child: Text(
                                judulForm,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: warnaTeksUtama(context),
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            const ThemeToggleButton(size: 38),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subjudulForm,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: warnaTeksSekunder(context),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 22),
                        if (!isMasuk) ...[
                          TextField(
                            controller: _namaCtrl,
                            enabled: !_sedangMemproses,
                            style: TextStyle(color: warnaTeksUtama(context)),
                            decoration: glassInputDecoration(
                              context,
                              label: isMitra
                                  ? 'Nama Pembudidaya / Kolam'
                                  : 'Nama Restoran / Usaha',
                              icon: isMitra
                                  ? Icons.person_outline
                                  : Icons.storefront_outlined,
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextField(
                          controller: _emailCtrl,
                          enabled: !_sedangMemproses,
                          keyboardType: TextInputType.emailAddress,
                          style: TextStyle(color: warnaTeksUtama(context)),
                          decoration: glassInputDecoration(
                            context,
                            label: 'Email',
                            hint: 'nama@saunglobster.com',
                            icon: Icons.email_outlined,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _passwordCtrl,
                          enabled: !_sedangMemproses,
                          obscureText: !_tampilPassword,
                          style: TextStyle(color: warnaTeksUtama(context)),
                          decoration: glassInputDecoration(
                            context,
                            label: 'Password',
                            icon: Icons.lock_outline,
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(
                                  () => _tampilPassword = !_tampilPassword,
                                );
                              },
                              icon: Icon(
                                _tampilPassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: warnaTeksSekunder(context),
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                        if (isMasuk) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: GestureDetector(
                              onTap: _sedangMemproses
                                  ? null
                                  : _bukaDialogLupaPassword,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                  horizontal: 2,
                                ),
                                child: Text(
                                  'Lupa password?',
                                  style: TextStyle(
                                    color: dark
                                        ? const Color(0xFFFF858D)
                                        : merah,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (!isMasuk) ...[
                          const SizedBox(height: 14),
                          TextField(
                            controller: _hpCtrl,
                            enabled: !_sedangMemproses,
                            keyboardType: TextInputType.phone,
                            style: TextStyle(color: warnaTeksUtama(context)),
                            decoration: glassInputDecoration(
                              context,
                              label: 'Nomor WhatsApp',
                              icon: Icons.phone_outlined,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _alamatCtrl,
                            enabled: !_sedangMemproses,
                            style: TextStyle(color: warnaTeksUtama(context)),
                            decoration: glassInputDecoration(
                              context,
                              label: isMitra
                                  ? 'Lokasi Kolam (Kota Baru Parahyangan)'
                                  : 'Alamat Pengiriman',
                              icon: Icons.location_on_outlined,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        GlassPrimaryButton(
                          label: isMasuk
                              ? 'Masuk'
                              : isMitra
                                  ? 'Daftar sebagai Mitra'
                                  : 'Daftar Sekarang',
                          isLoading: _sedangMemproses,
                          onPressed: _sedangMemproses ? null : _submit,
                        ),
                        const SizedBox(height: 18),
                        if (isMasuk)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Pelanggan baru? ',
                                style: TextStyle(
                                  color: warnaTeksSekunder(context),
                                  fontSize: 13,
                                ),
                              ),
                              GestureDetector(
                                onTap: () =>
                                    _pindahMode(_ModeAuth.daftarPelanggan),
                                child: Text(
                                  'Daftar sekarang',
                                  style: TextStyle(
                                    color: dark ? Colors.white : merah,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          )
                        else
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Sudah punya akun? ',
                                style: TextStyle(
                                  color: warnaTeksSekunder(context),
                                  fontSize: 13,
                                ),
                              ),
                              GestureDetector(
                                onTap: () => _pindahMode(_ModeAuth.masuk),
                                child: Text(
                                  'Masuk',
                                  style: TextStyle(
                                    color: dark ? Colors.white : merah,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  if (isMasuk) ...[
                    const SizedBox(height: 22),
                    GestureDetector(
                      onTap: () => _pindahMode(_ModeAuth.daftarMitra),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: dark
                              ? Colors.white.withValues(alpha: 0.05)
                              : Colors.white.withValues(alpha: 0.78),
                          border: Border.all(
                            color: dark
                                ? Colors.white.withValues(alpha: 0.12)
                                : merah.withValues(alpha: 0.2),
                          ),
                        ),
                        child: RichText(
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 12,
                              color: warnaTeksSekunder(context),
                            ),
                            children: [
                              const TextSpan(
                                text: 'Anda pembudidaya lobster? ',
                              ),
                              TextSpan(
                                text: 'Daftar Mitra Panen',
                                style: TextStyle(
                                  color: dark
                                      ? const Color(0xFFFF858D)
                                      : merah,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
