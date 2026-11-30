import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:saunglobster/screens/chat_pages.dart';
import 'package:saunglobster/services/notification_service.dart';
import 'package:saunglobster/state/data_saung_lobster.dart';
import 'package:saunglobster/widgets/komponen_ui.dart';

class NotifikasiPage extends StatelessWidget {
  const NotifikasiPage({super.key});

  IconData _ikonTipe(String tipe) {
    switch (tipe) {
      case 'sesi':
        return Icons.sensors_rounded;
      case 'panen':
        return Icons.move_to_inbox_rounded;
      case 'stok':
        return Icons.flash_on_rounded;
      case 'order':
        return Icons.local_shipping_rounded;
      case 'dana':
        return Icons.payments_rounded;
      case 'chat':
        return Icons.forum_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color _warnaTipe(String tipe) {
    switch (tipe) {
      case 'sesi':
      case 'dana':
        return hijau;
      case 'stok':
        return emas;
      case 'order':
        return const Color(0xFF3A86FF);
      case 'chat':
        return const Color(0xFF9B5DE5);
      default:
        return merah;
    }
  }

  String _formatWaktu(DateTime waktu) {
    final selisih = DateTime.now().difference(waktu);
    if (selisih.inMinutes < 1) return 'Baru saja';
    if (selisih.inMinutes < 60) return '${selisih.inMinutes} mnt lalu';
    if (selisih.inHours < 24) return '${selisih.inHours} jam lalu';
    return DateFormat('dd MMM, HH:mm').format(waktu);
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top + kToolbarHeight + 8;
    final uid = DataSaungLobster.instance.akunAktif?.id ?? '';
    final dark = isTemaGelap(context);
    final teksUtama = warnaTeksUtama(context);
    final teksSekunder = warnaTeksSekunder(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Notifikasi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          ValueListenableBuilder<int>(
            valueListenable: NotificationService.instance.jumlahBelumDibaca,
            builder: (context, unread, _) {
              if (unread <= 0 || uid.isEmpty) return const SizedBox.shrink();
              return TextButton.icon(
                onPressed: () async {
                  await NotificationService.instance.tandaiSemuaDibaca(uid);
                  if (!context.mounted) return;
                  await GlassFeedbackDialog.show(
                    context,
                    isSuccess: true,
                    title: 'Semua Ditandai Dibaca',
                    message: 'Seluruh notifikasi Anda kini berstatus sudah dibaca.',
                  );
                },
                icon: const Icon(
                  Icons.done_all_rounded,
                  size: 17,
                  color: hijau,
                ),
                label: const Text(
                  'Tandai Semua Dibaca',
                  style: TextStyle(
                    color: hijau,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: LiquidBackground(
        child: Stack(
          children: [
            ValueListenableBuilder<List<NotifikasiItem>>(
              valueListenable: NotificationService.instance.daftarNotifikasi,
              builder: (context, items, _) {
                if (items.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: GlassCard(
                        padding: const EdgeInsets.all(26),
                        borderRadius: 26,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: merah.withValues(alpha: 0.14),
                                border: Border.all(
                                  color: merah.withValues(alpha: 0.35),
                                ),
                              ),
                              child: const Icon(
                                Icons.notifications_none_rounded,
                                color: merah,
                                size: 30,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Belum Ada Notifikasi',
                              style: TextStyle(
                                color: teksUtama,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Pembaruan sesi penerimaan, stok lobster segar, dan status transaksi akan muncul di sini secara real-time.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: teksSekunder,
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                final belumDibaca =
                    items.where((n) => !n.sudahDibacaOleh(uid)).toList();
                final sudahDibaca =
                    items.where((n) => n.sudahDibacaOleh(uid)).toList();

                Widget bangunKartu(NotifikasiItem item, bool isUnread) {
                  final warna = _warnaTipe(item.tipe);
                  return GlassCard(
                    margin: const EdgeInsets.only(bottom: 11),
                    padding: const EdgeInsets.all(15),
                    borderRadius: 20,
                    onTap: () {
                      if (isUnread && uid.isNotEmpty) {
                        NotificationService.instance.tandaiDibaca(item.id, uid);
                      }
                      if (item.tipe == 'chat') {
                        final akun = DataSaungLobster.instance.akunAktif;
                        if (akun == null) return;
                        if (akun.peran == 'Admin') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const DaftarChatAdminPage(),
                            ),
                          );
                        } else {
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
                      }
                    },
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: warna.withValues(
                              alpha: isUnread ? 0.22 : 0.10,
                            ),
                            border: Border.all(
                              color: warna.withValues(
                                alpha: isUnread ? 0.55 : 0.25,
                              ),
                            ),
                          ),
                          child: Icon(
                            _ikonTipe(item.tipe),
                            color: isUnread
                                ? warna
                                : warna.withValues(alpha: 0.65),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.judul,
                                      style: TextStyle(
                                        color: isUnread
                                            ? teksUtama
                                            : teksUtama.withValues(alpha: 0.78),
                                        fontWeight: isUnread
                                            ? FontWeight.bold
                                            : FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  if (isUnread)
                                    Container(
                                      width: 9,
                                      height: 9,
                                      margin: const EdgeInsets.only(left: 6),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: merah,
                                        boxShadow: [
                                          BoxShadow(
                                            color: merah.withValues(alpha: 0.5),
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.pesan,
                                style: TextStyle(
                                  color: teksSekunder.withValues(
                                    alpha: isUnread ? 1.0 : 0.80,
                                  ),
                                  fontSize: 12.5,
                                  height: 1.38,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 12,
                                    color: teksSekunder.withValues(alpha: 0.7),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _formatWaktu(item.createdAt),
                                    style: TextStyle(
                                      color:
                                          teksSekunder.withValues(alpha: 0.75),
                                      fontSize: 11,
                                    ),
                                  ),
                                  if (isUnread) ...[
                                    const Spacer(),
                                    Text(
                                      'Ketuk untuk tandai dibaca',
                                      style: TextStyle(
                                        color: dark
                                            ? const Color(0xFFFF858D)
                                            : merah,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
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
                }

                return ListView(
                  padding: EdgeInsets.fromLTRB(18, topPad, 18, 32),
                  children: [
                    if (belumDibaca.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          judulBagian(context, 'Belum Dibaca'),
                          badgeStatus(
                            context,
                            '${belumDibaca.length} baru',
                            merah,
                          ),
                        ],
                      ),
                      ...belumDibaca.map((n) => bangunKartu(n, true)),
                      const SizedBox(height: 12),
                    ],
                    if (sudahDibaca.isNotEmpty) ...[
                      judulBagian(context, 'Sudah Dibaca'),
                      ...sudahDibaca.map((n) => bangunKartu(n, false)),
                    ],
                    ValueListenableBuilder<bool>(
                      valueListenable:
                          NotificationService.instance.adaNotifLainnya,
                      builder: (context, hasMore, _) {
                        if (!hasMore) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 8),
                          child: OutlinedButton.icon(
                            onPressed: NotificationService
                                .instance.muatLebihBanyakNotifikasi,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: merah,
                              side: BorderSide(
                                color: merah.withValues(alpha: 0.5),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            icon: const Icon(Icons.expand_more_rounded),
                            label: const Text(
                              'Muat Lebih Banyak',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                );
              },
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
