import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:saunglobster/firebase_options.dart';
import 'package:saunglobster/models/akun_pengguna.dart';
import 'package:saunglobster/screens/dashboard_page.dart';
import 'package:saunglobster/screens/login_page.dart';
import 'package:saunglobster/services/firebase_service.dart';
import 'package:saunglobster/services/media_location_service.dart';
import 'package:saunglobster/services/notification_service.dart';
import 'package:saunglobster/state/data_saung_lobster.dart';
import 'package:saunglobster/widgets/komponen_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await NotificationService.instance.initialize();
  await SaungFirebaseService.instance.seedInitialDataIfEmpty();
  await MediaLocationService.instance.muatKonfigurasiGudang();

  runApp(const SaungLobsterApp());
}

class SaungLobsterApp extends StatelessWidget {
  final Widget? homeOverride;

  const SaungLobsterApp({super.key, this.homeOverride});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: DataSaungLobster.instance,
      builder: (context, _) {
        final isDark = DataSaungLobster.instance.isDarkMode;

        return MaterialApp(
          navigatorKey: NotificationService.navigatorKey,
          debugShowCheckedModeBanner: false,
          title: 'SaungLobster',
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          theme: _buildTheme(Brightness.light),
          darkTheme: _buildTheme(Brightness.dark),
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            final clampedScaler = mq.textScaler.clamp(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.15,
            );
            return MediaQuery(
              data: mq.copyWith(textScaler: clampedScaler),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: _ConnectivityBannerWrapper(
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            );
          },
          home: homeOverride ?? const AuthGate(),
        );
      },
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final radius = BorderRadius.circular(18);
    final normalBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(
        color: dark
            ? Colors.white.withValues(alpha: 0.14)
            : merah.withValues(alpha: 0.14),
        width: 1.0,
      ),
    );
    final disabledBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(
        color: dark
            ? Colors.white.withValues(alpha: 0.08)
            : merah.withValues(alpha: 0.09),
        width: 1.0,
      ),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(
        color: merah.withValues(alpha: 0.90),
        width: 1.4,
      ),
    );
    final errorBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(
        color: merahTua.withValues(alpha: 0.85),
        width: 1.2,
      ),
    );

    return ThemeData(
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: merah,
        brightness: brightness,
        primary: merah,
        surface: dark ? const Color(0xFF1A0D10) : Colors.white,
      ),
      scaffoldBackgroundColor: dark ? latarGelap : latarTerang,
      useMaterial3: true,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.72),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: normalBorder,
        enabledBorder: normalBorder,
        focusedBorder: focusedBorder,
        disabledBorder: disabledBorder,
        errorBorder: errorBorder,
        focusedErrorBorder: focusedBorder,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: dark ? Colors.white : const Color(0xFF1F1215),
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? const Color(0xFF1E0E11) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: dark
                ? Colors.white.withValues(alpha: 0.18)
                : merah.withValues(alpha: 0.18),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: dark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.8),
        selectedColor: merah.withValues(alpha: dark ? 0.35 : 0.18),
        side: BorderSide(
          color: dark
              ? Colors.white.withValues(alpha: 0.18)
              : merah.withValues(alpha: 0.22),
        ),
        labelStyle: TextStyle(
          color: dark ? Colors.white : const Color(0xFF1F1215),
          fontSize: 12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark
            ? const Color(0xFF281216)
            : const Color(0xFF2B1317),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.15),
          ),
        ),
      ),
    );
  }
}

/// Wrapper global yang memantau status jaringan dan menampilkan banner offline ramping
class _ConnectivityBannerWrapper extends StatefulWidget {
  final Widget child;

  const _ConnectivityBannerWrapper({required this.child});

  @override
  State<_ConnectivityBannerWrapper> createState() =>
      _ConnectivityBannerWrapperState();
}

class _ConnectivityBannerWrapperState
    extends State<_ConnectivityBannerWrapper> {
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    _initConnectivity();
  }

  Future<void> _initConnectivity() async {
    try {
      final connectivity = Connectivity();
      final initial = await connectivity.checkConnectivity();
      _perbaruiStatus(initial);
      _connSub = connectivity.onConnectivityChanged.listen(
        _perbaruiStatus,
        onError: (_) {},
      );
    } catch (_) {
      // Aman di lingkungan test / platform tanpa plugin connectivity
    }
  }

  void _perbaruiStatus(List<ConnectivityResult> results) {
    final offline = results.isEmpty ||
        results.every((r) => r == ConnectivityResult.none);
    if (mounted && _isOffline != offline) {
      setState(() => _isOffline = offline);
    }
  }

  @override
  void dispose() {
    _connSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return Stack(
      children: [
        widget.child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            transitionBuilder: (child, anim) => SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -1),
                end: Offset.zero,
              ).animate(anim),
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: _isOffline
                ? Material(
                    key: const ValueKey('offline_banner'),
                    color: const Color(0xFFB71C1C),
                    elevation: 6,
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.fromLTRB(16, topPad + 7, 16, 8),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.wifi_off_rounded,
                            color: Colors.white,
                            size: 15,
                          ),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Koneksi internet terputus • Menunggu jaringan...',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('online_empty')),
          ),
        ),
      ],
    );
  }
}

/// Gerbang autentikasi berbasis StreamBuilder FirebaseAuth.authStateChanges().
/// Menyimpan tampilan aktif terakhir saat `sedangProsesAuth == true` agar
/// `LoginPage` maupun `DashboardPage` tidak pernah dibongkar mendadak ketika
/// modal/dialog feedback masih terbuka di Navigator (mencegah `_dependents.isEmpty`).
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  Widget? _activeScreen;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        return ValueListenableBuilder<bool>(
          valueListenable: SaungFirebaseService.instance.sedangProsesAuth,
          builder: (context, sedangProses, _) {
            // Tahan layar yang sedang aktif (baik LoginPage saat login/daftar
            // maupun DashboardPage saat hapus akun/logout) sampai seluruh modal
            // dan GlassFeedbackDialog benar-benar selesai ditutup.
            if (sedangProses) {
              return _activeScreen ??
                  const LoginPage(key: ValueKey('auth_login_page'));
            }

            if (authSnapshot.connectionState == ConnectionState.waiting) {
              return const _ProfileLoadingScreen(
                subtitle: 'Memeriksa sesi akun...',
              );
            }

            final user = authSnapshot.data;
            if (user == null) {
              const loginScreen = LoginPage(key: ValueKey('auth_login_page'));
              _activeScreen = loginScreen;
              return loginScreen;
            }

            final sessionScreen = _SessionProfileGate(
              key: ValueKey(user.uid),
              user: user,
            );
            _activeScreen = sessionScreen;
            return sessionScreen;
          },
        );
      },
    );
  }
}

/// Memuat dokumen profil `users/{uid}` sebelum masuk ke DashboardPage.
class _SessionProfileGate extends StatefulWidget {
  final User user;

  const _SessionProfileGate({super.key, required this.user});

  @override
  State<_SessionProfileGate> createState() => _SessionProfileGateState();
}

class _SessionProfileGateState extends State<_SessionProfileGate> {
  Future<AkunPengguna?>? _profileFuture;

  @override
  void initState() {
    super.initState();
    final cached = DataSaungLobster.instance.akunAktif;
    if (cached != null && cached.id == widget.user.uid && cached.isActive) {
      _profileFuture = Future.value(cached);
    } else {
      _profileFuture =
          SaungFirebaseService.instance.loadActiveSessionProfile(widget.user);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AkunPengguna?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _ProfileLoadingScreen(
            subtitle: 'Memuat profil & peran akun Anda...',
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: LiquidBackground(
              child: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: GlassCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            color: merah,
                            size: 46,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Gagal Memuat Profil',
                            style: TextStyle(
                              color: warnaTeksUtama(context),
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Periksa koneksi internet Anda lalu coba lagi.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: warnaTeksSekunder(context),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 18),
                          GlassPrimaryButton(
                            label: 'Coba Lagi',
                            icon: Icons.refresh_rounded,
                            onPressed: () {
                              setState(() {
                                _profileFuture = SaungFirebaseService.instance
                                    .loadActiveSessionProfile(widget.user);
                              });
                            },
                          ),
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: () => SaungFirebaseService.instance.signOut(),
                            child: Text(
                              'Kembali ke Halaman Masuk',
                              style: TextStyle(
                                color: warnaTeksSekunder(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        final profil = snapshot.data;
        if (profil == null || !profil.isActive) {
          return const LoginPage();
        }

        return const DashboardPage();
      },
    );
  }
}

class _ProfileLoadingScreen extends StatelessWidget {
  final String subtitle;

  const _ProfileLoadingScreen({required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LiquidBackground(
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 28),
              Container(
                width: 72,
                height: 72,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFFF9F5),
                  border: Border.all(
                    color: merah.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: merah.withValues(alpha: 0.28),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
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
              const SizedBox(height: 12),
              Text(
                'SAUNG LOBSTER',
                style: TextStyle(
                  color: warnaTeksUtama(context),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: warnaTeksSekunder(context),
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 12),
              const Expanded(
                child: GlassSkeletonList(
                  itemCount: 4,
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
