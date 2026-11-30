import 'package:flutter/material.dart';
import 'package:saunglobster/screens/admin_pages.dart';
import 'package:saunglobster/screens/chat_pages.dart';
import 'package:saunglobster/screens/kelola_member_page.dart';
import 'package:saunglobster/screens/notifikasi_page.dart';
import 'package:saunglobster/screens/petani_pages.dart';
import 'package:saunglobster/screens/pos_timbang_page.dart';
import 'package:saunglobster/screens/profil_page.dart';
import 'package:saunglobster/screens/restoran_pages.dart';
import 'package:saunglobster/screens/scan_qr_restock_page.dart';
import 'package:saunglobster/services/chat_service.dart';
import 'package:saunglobster/services/notification_service.dart';
import 'package:saunglobster/state/data_saung_lobster.dart';
import 'package:saunglobster/widgets/komponen_ui.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late final PageController _pageController;
  int _halaman = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _pindahHalaman(int index) {
    if (_halaman == index) return;
    setState(() => _halaman = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top + kToolbarHeight;

    return AnimatedBuilder(
      animation: DataSaungLobster.instance,
      builder: (context, _) {
        final akun = DataSaungLobster.instance.akunAktif;
        final peran = akun?.peran ?? 'Admin';

        final List<String> judul;
        final List<Widget> daftarHalaman;
        final List<GlassNavItem> navItems;
        final IconData actionIcon;
        final String actionTooltip;
        final List<GlassQuickAction> quickActions;

        if (peran == 'Admin') {
          judul = const [
            'SaungLobster',
            'Penerimaan Panen',
            'Stok & Harga',
            'Pesanan',
          ];
          daftarHalaman = [
            BerandaAdmin(onPindahTab: _pindahHalaman),
            const PenerimaanPage(),
            const KatalogAdminPage(),
            const PesananPage(),
          ];
          navItems = const [
            GlassNavItem(
              icon: Icons.grid_view_outlined,
              selectedIcon: Icons.grid_view_rounded,
              label: 'Beranda',
            ),
            GlassNavItem(
              icon: Icons.move_to_inbox_outlined,
              selectedIcon: Icons.move_to_inbox_rounded,
              label: 'Panen',
            ),
            GlassNavItem(
              icon: Icons.inventory_2_outlined,
              selectedIcon: Icons.inventory_2_rounded,
              label: 'Katalog',
            ),
            GlassNavItem(
              icon: Icons.receipt_long_outlined,
              selectedIcon: Icons.receipt_long_rounded,
              label: 'Order',
            ),
          ];
          actionIcon = Icons.add_rounded;
          actionTooltip = 'Aksi Cepat';
          quickActions = [
            GlassQuickAction(
              icon: Icons.qr_code_2_rounded,
              label: 'Pos Timbang & QR',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PosTimbangPage(),
                  ),
                );
              },
            ),
            GlassQuickAction(
              icon: Icons.qr_code_scanner_rounded,
              label: 'Scan QR Restock',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ScanQrRestockPage(),
                  ),
                );
              },
            ),
            GlassQuickAction(
              icon: Icons.receipt_long_rounded,
              label: 'Catat Order',
              onTap: () => bukaFormPesananAdmin(context),
            ),
            GlassQuickAction(
              icon: Icons.add_box_rounded,
              label: 'Tambah Stok',
              onTap: () => bukaDialogKategoriAdmin(context),
            ),
            GlassQuickAction(
              icon: Icons.groups_rounded,
              label: 'Kelola Member',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const KelolaMemberPage(),
                  ),
                );
              },
            ),
            GlassQuickAction(
              icon: Icons.person_pin_circle_rounded,
              label: 'Profil',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProfilPenggunaPage(tampilAppBar: true),
                  ),
                );
              },
            ),
          ];
        } else if (peran == 'Petani') {
          judul = const [
            'Mitra Panen',
            'Riwayat Setoran',
            'Profil Mitra',
          ];
          daftarHalaman = const [
            BerandaPetani(),
            RiwayatPetaniPage(),
            ProfilPenggunaPage(),
          ];
          navItems = const [
            GlassNavItem(
              icon: Icons.analytics_outlined,
              selectedIcon: Icons.analytics_rounded,
              label: 'Analitik',
            ),
            GlassNavItem(
              icon: Icons.history_rounded,
              selectedIcon: Icons.history_rounded,
              label: 'Riwayat',
            ),
            GlassNavItem(
              icon: Icons.person_outline_rounded,
              selectedIcon: Icons.person_rounded,
              label: 'Profil',
            ),
          ];
          actionIcon = Icons.add_rounded;
          actionTooltip = 'Aksi Mitra';
          quickActions = [
            GlassQuickAction(
              icon: Icons.send_rounded,
              label: 'Setor Panen',
              onTap: () => bukaFormSetorPanen(context),
            ),
            GlassQuickAction(
              icon: Icons.history_rounded,
              label: 'Riwayat',
              onTap: () => _pindahHalaman(1),
            ),
            GlassQuickAction(
              icon: Icons.person_outline_rounded,
              label: 'Profil',
              onTap: () => _pindahHalaman(2),
            ),
          ];
        } else {
          judul = const [
            'SaungLobster',
            'Flash Stock',
            'Pesanan Saya',
            'Profil Akun',
          ];
          daftarHalaman = [
            BerandaRestoranPage(onPindahTab: _pindahHalaman),
            const KatalogRestoranPage(),
            const PesananRestoranSayaPage(),
            const ProfilPenggunaPage(),
          ];
          navItems = const [
            GlassNavItem(
              icon: Icons.analytics_outlined,
              selectedIcon: Icons.analytics_rounded,
              label: 'Analitik',
            ),
            GlassNavItem(
              icon: Icons.flash_on_outlined,
              selectedIcon: Icons.flash_on_rounded,
              label: 'Katalog',
            ),
            GlassNavItem(
              icon: Icons.shopping_bag_outlined,
              selectedIcon: Icons.shopping_bag_rounded,
              label: 'Pesanan',
            ),
            GlassNavItem(
              icon: Icons.person_outline_rounded,
              selectedIcon: Icons.person_rounded,
              label: 'Profil',
            ),
          ];
          actionIcon = Icons.shopping_cart_checkout_rounded;
          actionTooltip = 'Checkout Cepat';
          quickActions = [
            GlassQuickAction(
              icon: Icons.add_shopping_cart_rounded,
              label: 'Checkout',
              onTap: () => bukaCheckoutRestoran(context),
            ),
            GlassQuickAction(
              icon: Icons.flash_on_rounded,
              label: 'Flash Stock',
              onTap: () => _pindahHalaman(1),
            ),
            GlassQuickAction(
              icon: Icons.person_outline_rounded,
              label: 'Profil',
              onTap: () => _pindahHalaman(3),
            ),
          ];
        }

        final safeIndex = _halaman >= daftarHalaman.length ? 0 : _halaman;

        return Stack(
          children: [
            Scaffold(
              extendBody: true,
              extendBodyBehindAppBar: true,
              appBar: AppBar(
                title: Text(
                  judul[safeIndex],
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
                actions: [
                  const ThemeToggleButton(size: 34),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<int>(
                    valueListenable: ChatService.instance.totalUnreadChat,
                    builder: (context, unreadChat, _) {
                      final dark = isTemaGelap(context);
                      return Tooltip(
                        message: peran == 'Admin'
                            ? 'Daftar Chat Mitra'
                            : 'Chat Admin SaungLobster',
                        child: GestureDetector(
                          onTap: () {
                            if (peran == 'Admin') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const DaftarChatAdminPage(),
                                ),
                              );
                            } else if (akun != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => RuangChatPage(
                                    partnerUid: akun.id,
                                    partnerName: akun.nama,
                                    partnerRole: akun.peran,
                                    partnerPhotoUrl: akun.photoUrl,
                                  ),
                                ),
                              );
                            }
                          },
                          child: SizedBox(
                            width: 38,
                            height: 38,
                            child: Stack(
                              alignment: Alignment.center,
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: dark
                                        ? Colors.white.withValues(alpha: 0.12)
                                        : Colors.white.withValues(alpha: 0.85),
                                    border: Border.all(
                                      color: dark
                                          ? Colors.white.withValues(alpha: 0.24)
                                          : merah.withValues(alpha: 0.25),
                                      width: 1.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: merah.withValues(alpha: 0.18),
                                        blurRadius: 10,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    unreadChat > 0
                                        ? Icons.chat_rounded
                                        : Icons.chat_bubble_outline_rounded,
                                    size: 17,
                                    color: dark ? Colors.white : merah,
                                  ),
                                ),
                                if (unreadChat > 0)
                                  Positioned(
                                    top: 0,
                                    right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1.5,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 16,
                                        minHeight: 16,
                                      ),
                                      decoration: BoxDecoration(
                                        color: merah,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.2,
                                        ),
                                      ),
                                      child: Text(
                                        unreadChat > 99
                                            ? '99+'
                                            : '$unreadChat',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          height: 1.1,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<int>(
                    valueListenable:
                        NotificationService.instance.jumlahBelumDibaca,
                    builder: (context, unreadCount, _) {
                      final dark = isTemaGelap(context);
                      return Tooltip(
                        message: 'Notifikasi',
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const NotifikasiPage(),
                              ),
                            );
                          },
                          child: SizedBox(
                            width: 38,
                            height: 38,
                            child: Stack(
                              alignment: Alignment.center,
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: dark
                                        ? Colors.white.withValues(alpha: 0.12)
                                        : Colors.white.withValues(alpha: 0.85),
                                    border: Border.all(
                                      color: dark
                                          ? Colors.white.withValues(alpha: 0.24)
                                          : merah.withValues(alpha: 0.25),
                                      width: 1.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: merah.withValues(alpha: 0.18),
                                        blurRadius: 10,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    unreadCount > 0
                                        ? Icons.notifications_active_rounded
                                        : Icons.notifications_none_rounded,
                                    size: 18,
                                    color: dark ? Colors.white : merah,
                                  ),
                                ),
                                if (unreadCount > 0)
                                  Positioned(
                                    top: 0,
                                    right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1.5,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 16,
                                        minHeight: 16,
                                      ),
                                      decoration: BoxDecoration(
                                        color: merah,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.2,
                                        ),
                                      ),
                                      child: Text(
                                        unreadCount > 99
                                            ? '99+'
                                            : '$unreadCount',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          height: 1.1,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: GlassAvatar(
                      akun: akun,
                      radius: 18,
                      onTap: () {
                        if (peran == 'Admin') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const ProfilPenggunaPage(tampilAppBar: true),
                            ),
                          );
                        } else {
                          _pindahHalaman(daftarHalaman.length - 1);
                        }
                      },
                    ),
                  ),
                ],
              ),
              body: LiquidBackground(
                child: Stack(
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: topPad),
                      child: PageView(
                        controller: _pageController,
                        physics: const BouncingScrollPhysics(),
                        onPageChanged: (index) {
                          setState(() => _halaman = index);
                        },
                        children: daftarHalaman,
                      ),
                    ),
                    TopHeaderFade(height: topPad),
                  ],
                ),
              ),
            ),

            // Navigasi Split Glass + Speed Dial Vertikal + Full-Screen Blur
            Positioned.fill(
              child: LiquidGlassNavOverlay(
                pageController: _pageController,
                selectedIndex: safeIndex,
                items: navItems,
                onTap: _pindahHalaman,
                actionIcon: actionIcon,
                actionTooltip: actionTooltip,
                quickActions: quickActions,
              ),
            ),
          ],
        );
      },
    );
  }
}