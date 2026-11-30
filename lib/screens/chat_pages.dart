import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:saunglobster/models/akun_pengguna.dart';
import 'package:saunglobster/services/chat_service.dart';
import 'package:saunglobster/services/media_location_service.dart';
import 'package:saunglobster/state/data_saung_lobster.dart';
import 'package:saunglobster/widgets/komponen_ui.dart';

// =====================================================
// 1. DAFTAR CHAT ADMIN (HUB-AND-SPOKE SEMUA MITRA)
// =====================================================
class DaftarChatAdminPage extends StatefulWidget {
  const DaftarChatAdminPage({super.key});

  @override
  State<DaftarChatAdminPage> createState() => _DaftarChatAdminPageState();
}

class _DaftarChatAdminPageState extends State<DaftarChatAdminPage> {
  String _filterPeran = 'Semua';
  String _kataKunci = '';
  int _refreshNonce = 0;

  String _formatWaktu(DateTime? dt) {
    if (dt == null) return '';
    final now = DateTime.now();
    final isToday =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    if (isToday) return DateFormat('HH:mm').format(dt);
    return DateFormat('dd MMM').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top + kToolbarHeight + 8;
    final teksUtama = warnaTeksUtama(context);
    final teksSekunder = warnaTeksSekunder(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Pesan Mitra',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: ThemeToggleButton(size: 34),
          ),
        ],
      ),
      body: LiquidBackground(
        child: Stack(
          children: [
            Column(
              children: [
                SizedBox(height: topPad),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: TextField(
                    onChanged: (v) => setState(() => _kataKunci = v),
                    style: TextStyle(color: teksUtama),
                    decoration: glassInputDecoration(
                      context,
                      label: 'Cari nama mitra atau pesan...',
                      icon: Icons.search_rounded,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: ['Semua', 'Petani', 'Restoran'].map((tab) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(tab),
                          selected: _filterPeran == tab,
                          onSelected: (_) =>
                              setState(() => _filterPeran = tab),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: StreamBuilder<List<ChatRoom>>(
                    key: ValueKey('rooms_$_refreshNonce'),
                    stream: ChatService.instance.streamDaftarRoomAdmin(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const GlassSkeletonList(itemCount: 5);
                      }
                      if (snapshot.hasError) {
                        return GlassErrorStateCard(
                          message:
                              'Gagal memuat daftar percakapan. Periksa jaringan lalu coba lagi.',
                          onRetry: () => setState(() => _refreshNonce++),
                        );
                      }

                      final q = _kataKunci.trim().toLowerCase();
                      final rooms = (snapshot.data ?? []).where((r) {
                        final cocokPeran = _filterPeran == 'Semua' ||
                            r.partnerRole == _filterPeran;
                        final cocokTeks = q.isEmpty ||
                            r.partnerName.toLowerCase().contains(q) ||
                            r.lastMessage.toLowerCase().contains(q);
                        return cocokPeran && cocokTeks;
                      }).toList();

                      if (rooms.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: GlassCard(
                              padding: const EdgeInsets.all(24),
                              borderRadius: 24,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    color: teksSekunder,
                                    size: 40,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Belum Ada Percakapan',
                                    style: TextStyle(
                                      color: teksUtama,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Pesan dari Petani atau Restoran akan tampil real-time di sini.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: teksSekunder,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      return RefreshIndicator(
                        color: merah,
                        onRefresh: () async {
                          setState(() => _refreshNonce++);
                          await Future<void>.delayed(
                            const Duration(milliseconds: 250),
                          );
                        },
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                          itemCount: rooms.length,
                          itemBuilder: (context, index) {
                            final room = rooms[index];
                            final isPetani = room.partnerRole == 'Petani';
                            final warnaRole =
                                isPetani ? hijau : const Color(0xFF3A86FF);
                            final dummyAkun = AkunPengguna(
                              id: room.partnerUid,
                              nama: room.partnerName,
                              username: room.partnerName,
                              email: '',
                              peran: room.partnerRole,
                              noHp: '',
                              alamat: '',
                              photoUrl: room.partnerPhotoUrl,
                              avatarColorIndex: isPetani ? 1 : 3,
                            );

                            return GlassCard(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              borderRadius: 20,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => RuangChatPage(
                                      partnerUid: room.partnerUid,
                                      partnerName: room.partnerName,
                                      partnerRole: room.partnerRole,
                                      partnerPhotoUrl: room.partnerPhotoUrl,
                                    ),
                                  ),
                                );
                              },
                              child: Row(
                                children: [
                                  GlassAvatar(akun: dummyAkun, radius: 24),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                room.partnerName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: teksUtama,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14.5,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              _formatWaktu(room.lastMessageAt),
                                              style: TextStyle(
                                                color: teksSekunder,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            badgeStatus(
                                              context,
                                              room.partnerRole,
                                              warnaRole,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                room.lastMessage.isEmpty
                                                    ? 'Belum ada pesan'
                                                    : room.lastMessage,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: room.unreadByAdmin > 0
                                                      ? teksUtama
                                                      : teksSekunder,
                                                  fontWeight:
                                                      room.unreadByAdmin > 0
                                                          ? FontWeight.w600
                                                          : FontWeight.normal,
                                                  fontSize: 12.5,
                                                ),
                                              ),
                                            ),
                                            if (room.unreadByAdmin > 0) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 2.5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: merah,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  room.unreadByAdmin > 99
                                                      ? '99+'
                                                      : '${room.unreadByAdmin}',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            TopHeaderFade(
              height: MediaQuery.of(context).padding.top + kToolbarHeight,
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// 2. RUANG CHAT REAL-TIME (ADMIN <-> PETANI / RESTORAN)
// =====================================================
class RuangChatPage extends StatefulWidget {
  final String partnerUid;
  final String partnerName;
  final String partnerRole; // 'Petani' | 'Restoran'
  final String? partnerPhotoUrl;
  final String? initialRefTransaksiId;

  const RuangChatPage({
    super.key,
    required this.partnerUid,
    required this.partnerName,
    required this.partnerRole,
    this.partnerPhotoUrl,
    this.initialRefTransaksiId,
  });

  @override
  State<RuangChatPage> createState() => _RuangChatPageState();
}

class _RuangChatPageState extends State<RuangChatPage> {
  final _pesanCtrl = TextEditingController();
  late final String _roomId;
  String? _refTransaksiAktif;
  String? _fotoDraftBase64;
  bool _sedangKirim = false;
  int _limitPesan = 30;

  bool get _isUserAdmin => DataSaungLobster.instance.akunAktif?.peran == 'Admin';

  @override
  void initState() {
    super.initState();
    _roomId = ChatService.roomIdForPartner(widget.partnerUid);
    _refTransaksiAktif = widget.initialRefTransaksiId;
    _inisialisasiRoom();
  }

  Future<void> _inisialisasiRoom() async {
    await ChatService.instance.pastikanRoomAda(
      partnerUid: widget.partnerUid,
      partnerName: widget.partnerName,
      partnerRole: widget.partnerRole,
      partnerPhotoUrl: widget.partnerPhotoUrl,
    );
    await ChatService.instance.tandaiRoomDibaca(
      roomId: _roomId,
      isAdmin: _isUserAdmin,
    );
  }

  @override
  void dispose() {
    _pesanCtrl.dispose();
    super.dispose();
  }

  Future<void> _pilihFotoChat() async {
    if (_sedangKirim) return;
    final hasil = await MediaLocationService.instance.pilihSumberFoto(
      context,
      sudahAdaFoto: _fotoDraftBase64 != null,
      judul: 'Kirim Foto di Chat',
      subjudul: 'Foto dikompres otomatis <= 300 KB (Spark Plan)',
    );
    if (hasil == null || !mounted) return;
    if (hasil.errorMessage != null) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Gagal Memuat Foto',
        message: hasil.errorMessage!,
      );
      return;
    }
    setState(() {
      _fotoDraftBase64 = hasil.hapusFoto ? null : hasil.dataUri;
    });
  }

  Future<void> _kirimPesan() async {
    if (_sedangKirim) return;
    final akun = DataSaungLobster.instance.akunAktif;
    if (akun == null) return;

    final teks = _pesanCtrl.text.trim();
    final foto = _fotoDraftBase64;
    if (teks.isEmpty && foto == null) return;

    setState(() => _sedangKirim = true);
    final err = await ChatService.instance.kirimPesan(
      partnerUid: widget.partnerUid,
      partnerName: widget.partnerName,
      partnerRole: widget.partnerRole,
      partnerPhotoUrl: widget.partnerPhotoUrl,
      pengirim: akun,
      text: teks,
      imageUrl: foto,
      refTransaksiId: _refTransaksiAktif,
    );

    if (!mounted) return;
    setState(() => _sedangKirim = false);

    if (err != null) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Pesan Gagal Terkirim',
        message: err,
      );
      return;
    }

    _pesanCtrl.clear();
    setState(() {
      _fotoDraftBase64 = null;
      _refTransaksiAktif = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top + kToolbarHeight;
    final dark = isTemaGelap(context);
    final teksUtama = warnaTeksUtama(context);
    final teksSekunder = warnaTeksSekunder(context);
    final akunSaya = DataSaungLobster.instance.akunAktif;

    final judulLawan =
        _isUserAdmin ? widget.partnerName : 'Admin SaungLobster';
    final subjudulLawan = _isUserAdmin
        ? 'Mitra ${widget.partnerRole}'
        : 'Layanan Resmi & Pusat Gudang';
    final warnaBadge = widget.partnerRole == 'Petani'
        ? hijau
        : const Color(0xFF3A86FF);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isUserAdmin
                    ? warnaBadge.withValues(alpha: 0.2)
                    : const Color(0xFFFFF9F5),
                border: Border.all(
                  color: _isUserAdmin
                      ? warnaBadge.withValues(alpha: 0.5)
                      : merah.withValues(alpha: 0.4),
                ),
              ),
              child: _isUserAdmin
                  ? GlassAvatar(
                      akun: AkunPengguna(
                        id: widget.partnerUid,
                        nama: widget.partnerName,
                        username: widget.partnerName,
                        email: '',
                        peran: widget.partnerRole,
                        noHp: '',
                        alamat: '',
                        photoUrl: widget.partnerPhotoUrl,
                        avatarColorIndex:
                            widget.partnerRole == 'Petani' ? 1 : 3,
                      ),
                      radius: 17,
                    )
                  : Padding(
                      padding: const EdgeInsets.all(3),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/logo_saung_lobster.jpeg',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judulLawan,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15.5,
                    ),
                  ),
                  Text(
                    subjudulLawan,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: teksSekunder, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (_isUserAdmin)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: badgeStatus(context, widget.partnerRole, warnaBadge),
              ),
            ),
        ],
      ),
      body: LiquidBackground(
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: StreamBuilder<List<ChatMessage>>(
                    stream: ChatService.instance.streamPesan(
                      _roomId,
                      limit: _limitPesan,
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Padding(
                          padding: EdgeInsets.only(top: topPad + 8),
                          child: const GlassSkeletonList(itemCount: 4),
                        );
                      }

                      if (snapshot.hasError) {
                        return Padding(
                          padding: EdgeInsets.only(top: topPad),
                          child: GlassErrorStateCard(
                            message:
                                'Gagal memuat pesan chat. Periksa koneksi internet Anda.',
                            onRetry: () => setState(() {}),
                          ),
                        );
                      }

                      final messages = snapshot.data ?? [];
                      // Pastikan unread counter di-reset setiap pesan baru diterima saat room terbuka
                      if (messages.isNotEmpty) {
                        ChatService.instance.tandaiRoomDibaca(
                          roomId: _roomId,
                          isAdmin: _isUserAdmin,
                        );
                      }

                      if (messages.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(28, topPad, 28, 20),
                            child: GlassCard(
                              padding: const EdgeInsets.all(22),
                              borderRadius: 24,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.forum_outlined,
                                    color: merah,
                                    size: 38,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Mulai Percakapan',
                                    style: TextStyle(
                                      color: teksUtama,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    _isUserAdmin
                                        ? 'Kirim pesan koordinasi panen atau pengiriman ke ${widget.partnerName}.'
                                        : 'Tanyakan stok, jadwal jemput panen, atau status pesanan langsung ke Admin SaungLobster.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: teksSekunder,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      final adaLebihBanyak = messages.length >= _limitPesan;

                      return ListView.builder(
                        reverse: true,
                        padding: EdgeInsets.fromLTRB(
                          14,
                          topPad + 12,
                          14,
                          14,
                        ),
                        itemCount: messages.length + (adaLebihBanyak ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= messages.length) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Center(
                                child: TextButton.icon(
                                  onPressed: () =>
                                      setState(() => _limitPesan += 30),
                                  icon: const Icon(
                                    Icons.history_rounded,
                                    size: 16,
                                    color: merah,
                                  ),
                                  label: const Text(
                                    'Muat Pesan Sebelumnya',
                                    style: TextStyle(
                                      color: merah,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }

                          final msg = messages[index];
                          final isMine = msg.senderUid == akunSaya?.id;
                          final waktuStr =
                              DateFormat('HH:mm').format(msg.createdAt);

                          return Align(
                            alignment: isMine
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.78,
                              ),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.only(
                                    topLeft: const Radius.circular(20),
                                    topRight: const Radius.circular(20),
                                    bottomLeft:
                                        Radius.circular(isMine ? 20 : 6),
                                    bottomRight:
                                        Radius.circular(isMine ? 6 : 20),
                                  ),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                      sigmaX: 14,
                                      sigmaY: 14,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.fromLTRB(
                                        13,
                                        10,
                                        13,
                                        8,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: isMine
                                              ? [
                                                  merah.withValues(alpha: 0.90),
                                                  merahTua.withValues(
                                                    alpha: 0.88,
                                                  ),
                                                ]
                                              : dark
                                                  ? [
                                                      Colors.white.withValues(
                                                        alpha: 0.14,
                                                      ),
                                                      Colors.white.withValues(
                                                        alpha: 0.06,
                                                      ),
                                                    ]
                                                  : [
                                                      Colors.white.withValues(
                                                        alpha: 0.92,
                                                      ),
                                                      Colors.white.withValues(
                                                        alpha: 0.76,
                                                      ),
                                                    ],
                                        ),
                                        borderRadius: BorderRadius.only(
                                          topLeft: const Radius.circular(20),
                                          topRight: const Radius.circular(20),
                                          bottomLeft:
                                              Radius.circular(isMine ? 20 : 6),
                                          bottomRight:
                                              Radius.circular(isMine ? 6 : 20),
                                        ),
                                        border: Border.all(
                                          color: isMine
                                              ? Colors.white
                                                  .withValues(alpha: 0.28)
                                              : dark
                                                  ? Colors.white
                                                      .withValues(alpha: 0.18)
                                                  : merah
                                                      .withValues(alpha: 0.18),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (msg.refTransaksiId != null &&
                                              msg.refTransaksiId!
                                                  .isNotEmpty) ...[
                                            Container(
                                              margin: const EdgeInsets.only(
                                                bottom: 6,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                color: isMine
                                                    ? Colors.black.withValues(
                                                        alpha: 0.22,
                                                      )
                                                    : merah.withValues(
                                                        alpha: 0.14,
                                                      ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.receipt_long_rounded,
                                                    size: 12,
                                                    color: isMine
                                                        ? Colors.white
                                                        : merah,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'Ref: ${msg.refTransaksiId}',
                                                    style: TextStyle(
                                                      color: isMine
                                                          ? Colors.white
                                                          : merah,
                                                      fontSize: 10.5,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                          if (msg.imageUrl != null &&
                                              msg.imageUrl!.isNotEmpty) ...[
                                            GestureDetector(
                                              onTap: () =>
                                                  showFullscreenPhotoDialog(
                                                context,
                                                source: msg.imageUrl!,
                                                title: 'Foto Chat ($waktuStr)',
                                              ),
                                              child: Padding(
                                                padding: EdgeInsets.only(
                                                  bottom: msg.text.isNotEmpty
                                                      ? 8
                                                      : 4,
                                                ),
                                                child: AdaptivePhotoView(
                                                  source: msg.imageUrl,
                                                  width: 210,
                                                  height: 165,
                                                  fit: BoxFit.cover,
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                ),
                                              ),
                                            ),
                                          ],
                                          if (msg.text.isNotEmpty)
                                            Text(
                                              msg.text,
                                              style: TextStyle(
                                                color: isMine
                                                    ? Colors.white
                                                    : teksUtama,
                                                fontSize: 13.5,
                                                height: 1.38,
                                              ),
                                            ),
                                          const SizedBox(height: 4),
                                          Align(
                                            alignment: Alignment.bottomRight,
                                            child: Text(
                                              waktuStr,
                                              style: TextStyle(
                                                color: isMine
                                                    ? Colors.white70
                                                    : teksSekunder,
                                                fontSize: 10,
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
                        },
                      );
                    },
                  ),
                ),

                // BAR INPUT BAWAH KAPSUL LIQUID GLASS
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_refTransaksiAktif != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: merah.withValues(alpha: dark ? 0.20 : 0.12),
                              border: Border.all(
                                color: merah.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.receipt_long_rounded,
                                  color: merah,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Membahas transaksi $_refTransaksiAktif',
                                    style: TextStyle(
                                      color: teksUtama,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => setState(
                                    () => _refTransaksiAktif = null,
                                  ),
                                  child: Icon(
                                    Icons.close_rounded,
                                    color: teksSekunder,
                                    size: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (_fotoDraftBase64 != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              color: dark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.white.withValues(alpha: 0.82),
                              border: Border.all(
                                color: merah.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                AdaptivePhotoView(
                                  source: _fotoDraftBase64,
                                  width: 52,
                                  height: 52,
                                  fit: BoxFit.cover,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Foto siap dikirim (Base64)',
                                    style: TextStyle(
                                      color: teksUtama,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => setState(
                                    () => _fotoDraftBase64 = null,
                                  ),
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: merah,
                                    size: 19,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            GestureDetector(
                              onTap: _pilihFotoChat,
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: dark
                                      ? Colors.white.withValues(alpha: 0.10)
                                      : Colors.white.withValues(alpha: 0.85),
                                  border: Border.all(
                                    color: dark
                                        ? Colors.white.withValues(alpha: 0.22)
                                        : merah.withValues(alpha: 0.24),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.add_a_photo_rounded,
                                  color: merah,
                                  size: 21,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _pesanCtrl,
                                enabled: !_sedangKirim,
                                minLines: 1,
                                maxLines: 4,
                                style: TextStyle(color: teksUtama),
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _kirimPesan(),
                                decoration: glassInputDecoration(
                                  context,
                                  label: 'Tulis pesan...',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: _sedangKirim ? null : _kirimPesan,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: _sedangKirim
                                        ? [
                                            merah.withValues(alpha: 0.65),
                                            merahTua.withValues(alpha: 0.65),
                                          ]
                                        : const [merah, merahTua],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.4),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: merah.withValues(alpha: 0.36),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: _sedangKirim
                                    ? const Center(
                                        child: SizedBox(
                                          width: 19,
                                          height: 19,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: Colors.white,
                                          ),
                                        ),
                                      )
                                    : const Icon(
                                        Icons.send_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            TopHeaderFade(height: topPad),
          ],
        ),
      ),
    );
  }
}
