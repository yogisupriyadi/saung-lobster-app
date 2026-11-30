import 'dart:async';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:saunglobster/screens/notifikasi_page.dart';
import 'package:saunglobster/widgets/komponen_ui.dart';

class NotifikasiItem {
  final String id;
  final String? targetRole;
  final String? targetUid;
  final String judul;
  final String pesan;
  final String tipe; // 'sesi' | 'panen' | 'stok' | 'order' | 'dana' | 'umum'
  final List<String> readBy;
  final DateTime createdAt;

  const NotifikasiItem({
    required this.id,
    this.targetRole,
    this.targetUid,
    required this.judul,
    required this.pesan,
    required this.tipe,
    required this.readBy,
    required this.createdAt,
  });

  bool sudahDibacaOleh(String uid) => readBy.contains(uid);

  factory NotifikasiItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data() ?? <String, dynamic>{};
    DateTime created = DateTime.now();
    final rawCreated = d['createdAt'];
    if (rawCreated is Timestamp) {
      created = rawCreated.toDate();
    } else if (rawCreated is String) {
      created = DateTime.tryParse(rawCreated) ?? DateTime.now();
    }

    final rawReadBy = d['readBy'];
    final listRead = rawReadBy is List
        ? rawReadBy.map((e) => e.toString()).toList()
        : <String>[];

    return NotifikasiItem(
      id: doc.id,
      targetRole: d['targetRole'] as String?,
      targetUid: d['targetUid'] as String?,
      judul: (d['judul'] as String?) ?? 'Notifikasi SaungLobster',
      pesan: (d['pesan'] as String?) ?? '',
      tipe: (d['tipe'] as String?) ?? 'umum',
      readBy: listRead,
      createdAt: created,
    );
  }
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static const String _channelId = 'saung_lobster_realtime_channel';
  static const String _channelName = 'Notifikasi SaungLobster';
  static const String _channelDesc =
      'Pembaruan real-time sesi panen, stok lobster segar, dan status pesanan.';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  final ValueNotifier<List<NotifikasiItem>> daftarNotifikasi =
      ValueNotifier<List<NotifikasiItem>>([]);
  final ValueNotifier<int> jumlahBelumDibaca = ValueNotifier<int>(0);
  final ValueNotifier<bool> adaNotifLainnya = ValueNotifier<bool>(false);

  int _notifLimit = 20;
  bool _initialized = false;
  DateTime _waktuMulaiSesi = DateTime.now();
  bool _initialSnapshotHandled = false;
  final Set<String> _shownIds = <String>{};

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _notifSub;
  String? _listeningUid;
  String? _listeningRole;

  OverlayEntry? _activeBanner;
  Timer? _bannerTimer;

  /// Inisialisasi channel notifikasi lokal Android + izin POST_NOTIFICATIONS secara aman.
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);

      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (_) => _bukaHalamanNotifikasi(),
      );

      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidPlugin != null) {
        const channel = AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.high,
        );
        await androidPlugin.createNotificationChannel(channel);
        await androidPlugin.requestNotificationsPermission();
      }

      try {
        await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
      } catch (e) {
        debugPrint('FCM requestPermission skipped: $e');
      }

      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService initialize skipped/failed: $e');
    }
  }

  /// Menyimpan FCM token perangkat ke dokumen `users/{uid}` jika tersedia.
  Future<void> simpanFcmTokenKeUser(String uid) async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.trim().isNotEmpty) {
        await FirebaseFirestore.instance.collection('users').doc(uid).set(
          {'fcmToken': token.trim()},
          SetOptions(merge: true),
        );
      }
    } catch (e) {
      debugPrint('simpanFcmTokenKeUser skipped: $e');
    }
  }

  /// Mendengarkan koleksi Firestore `notifications` secara real-time untuk user aktif.
  void mulaiDengarkanNotifikasi({
    required String uid,
    required String peran,
  }) {
    if (_listeningUid == uid &&
        _listeningRole == peran &&
        _notifSub != null) {
      return;
    }

    hentikanListener();

    _listeningUid = uid;
    _listeningRole = peran;
    _notifLimit = 20;
    _waktuMulaiSesi = DateTime.now();
    _initialSnapshotHandled = false;
    _shownIds.clear();

    simpanFcmTokenKeUser(uid);
    _pasangStreamNotifikasi(uid: uid, peran: peran);
  }

  /// Menaikkan batas paginasi notifikasi +20 secara dinamis.
  void muatLebihBanyakNotifikasi() {
    final uid = _listeningUid;
    final peran = _listeningRole;
    if (uid == null || peran == null) return;
    _notifLimit += 20;
    _pasangStreamNotifikasi(uid: uid, peran: peran);
  }

  void _pasangStreamNotifikasi({
    required String uid,
    required String peran,
  }) {
    _notifSub?.cancel();
    _notifSub = FirebaseFirestore.instance
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(_notifLimit)
        .snapshots()
        .listen(
      (snapshot) {
        adaNotifLainnya.value = snapshot.docs.length >= _notifLimit;
        final cocok = snapshot.docs
            .map(NotifikasiItem.fromFirestore)
            .where((item) {
          final matchUid = item.targetUid != null && item.targetUid == uid;
          final matchRole =
              item.targetRole != null && item.targetRole == peran;
          return matchUid || matchRole;
        }).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        daftarNotifikasi.value = cocok;
        jumlahBelumDibaca.value =
            cocok.where((n) => !n.sudahDibacaOleh(uid)).length;

        if (!_initialSnapshotHandled) {
          _initialSnapshotHandled = true;
          for (final item in cocok) {
            _shownIds.add(item.id);
          }
          return;
        }

        // Trigger pop-up lokal + Floating Notification Bar untuk dokumen BARU
        for (final change in snapshot.docChanges) {
          if (change.type != DocumentChangeType.added) continue;
          final item = NotifikasiItem.fromFirestore(change.doc);
          final matchUid = item.targetUid != null && item.targetUid == uid;
          final matchRole =
              item.targetRole != null && item.targetRole == peran;
          if (!matchUid && !matchRole) continue;
          if (_shownIds.contains(item.id)) continue;

          // Hanya tampilkan jika dokumen benar-benar baru setelah sesi dimulai
          // (toleransi 3 detik untuk clock skew serverTimestamp)
          final batas = _waktuMulaiSesi.subtract(const Duration(seconds: 3));
          if (item.createdAt.isBefore(batas)) {
            _shownIds.add(item.id);
            continue;
          }

          _shownIds.add(item.id);
          _tampilkanPopUpLokal(item);
          tampilkanFloatingBanner(item, uidAktif: uid);
        }
      },
      onError: (Object err) {
        debugPrint('Notification stream error: $err');
      },
    );
  }

  /// Mengirim notifikasi baru ke koleksi Firestore `notifications`.
  Future<void> kirimNotifikasi({
    String? targetRole,
    String? targetUid,
    required String judul,
    required String pesan,
    required String tipe,
  }) async {
    if ((targetRole == null || targetRole.isEmpty) &&
        (targetUid == null || targetUid.isEmpty)) {
      return;
    }
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'targetRole': targetRole,
        'targetUid': targetUid,
        'judul': judul,
        'pesan': pesan,
        'tipe': tipe,
        'readBy': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('kirimNotifikasi failed: $e');
    }
  }

  Future<void> tandaiDibaca(String notifId, String uid) async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notifId)
          .update({
        'readBy': FieldValue.arrayUnion([uid]),
      });
    } catch (e) {
      debugPrint('tandaiDibaca failed: $e');
    }
  }

  Future<void> tandaiSemuaDibaca(String uid) async {
    try {
      final unread = daftarNotifikasi.value
          .where((n) => !n.sudahDibacaOleh(uid))
          .toList();
      if (unread.isEmpty) return;

      final batch = FirebaseFirestore.instance.batch();
      final col = FirebaseFirestore.instance.collection('notifications');
      for (final item in unread) {
        batch.update(col.doc(item.id), {
          'readBy': FieldValue.arrayUnion([uid]),
        });
      }
      await batch.commit();
    } catch (e) {
      debugPrint('tandaiSemuaDibaca failed: $e');
    }
  }

  Future<void> _tampilkanPopUpLokal(NotifikasiItem item) async {
    if (!_initialized) return;
    try {
      const androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
      );
      const details = NotificationDetails(android: androidDetails);
      await _localNotifications.show(
        id: item.id.hashCode & 0x7FFFFFFF,
        title: item.judul,
        body: item.pesan,
        notificationDetails: details,
        payload: item.id,
      );
    } catch (e) {
      debugPrint('_tampilkanPopUpLokal skipped: $e');
    }
  }

  /// Menampilkan Floating Liquid Glass Notification Bar di bagian atas layar selama 4 detik.
  void tampilkanFloatingBanner(NotifikasiItem item, {String? uidAktif}) {
    final overlay = navigatorKey.currentState?.overlay;
    if (overlay == null) return;

    _tutupBannerAktif();

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _FloatingGlassNotifBanner(
        item: item,
        onDismiss: () {
          if (_activeBanner == entry) {
            _tutupBannerAktif();
          }
        },
        onTap: () {
          if (_activeBanner == entry) {
            _tutupBannerAktif();
          }
          if (uidAktif != null && uidAktif.isNotEmpty) {
            tandaiDibaca(item.id, uidAktif);
          }
          _bukaHalamanNotifikasi();
        },
      ),
    );

    _activeBanner = entry;
    overlay.insert(entry);
    _bannerTimer = Timer(const Duration(seconds: 4), () {
      if (_activeBanner == entry) {
        _tutupBannerAktif();
      }
    });
  }

  /// Menutup Floating Notification Bar overlay jika sedang tampil.
  void tutupBannerAktif() => _tutupBannerAktif();

  void _tutupBannerAktif() {
    _bannerTimer?.cancel();
    _bannerTimer = null;
    try {
      _activeBanner?.remove();
    } catch (_) {}
    _activeBanner = null;
  }

  void _bukaHalamanNotifikasi() {
    final nav = navigatorKey.currentState;
    if (nav == null) return;
    nav.push(
      MaterialPageRoute<void>(builder: (_) => const NotifikasiPage()),
    );
  }

  void hentikanListener() {
    _notifSub?.cancel();
    _notifSub = null;
    _listeningUid = null;
    _listeningRole = null;
    _initialSnapshotHandled = false;
    _shownIds.clear();
    _tutupBannerAktif();
    daftarNotifikasi.value = [];
    jumlahBelumDibaca.value = 0;
    adaNotifLainnya.value = false;
    _notifLimit = 20;
  }
}

class _FloatingGlassNotifBanner extends StatefulWidget {
  final NotifikasiItem item;
  final VoidCallback onDismiss;
  final VoidCallback onTap;

  const _FloatingGlassNotifBanner({
    required this.item,
    required this.onDismiss,
    required this.onTap,
  });

  @override
  State<_FloatingGlassNotifBanner> createState() =>
      _FloatingGlassNotifBannerState();
}

class _FloatingGlassNotifBannerState extends State<_FloatingGlassNotifBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -1.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.stop();
    _controller.dispose();
    super.dispose();
  }

  Color _warnaAksen() {
    switch (widget.item.tipe) {
      case 'sesi':
      case 'dana':
        return hijau;
      case 'stok':
        return emas;
      default:
        return merah;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = isTemaGelap(context);
    final topPad = MediaQuery.of(context).padding.top + 10;
    final aksen = _warnaAksen();

    return Positioned(
      top: topPad,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slide,
        child: FadeTransition(
          opacity: _fade,
          child: Dismissible(
            key: ValueKey('banner_${widget.item.id}'),
            direction: DismissDirection.up,
            onDismissed: (_) => widget.onDismiss(),
            child: Material(
              type: MaterialType.transparency,
              child: GestureDetector(
                onTap: widget.onTap,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: dark
                              ? [
                                  const Color(0xFF311319)
                                      .withValues(alpha: 0.94),
                                  const Color(0xFF190A0E)
                                      .withValues(alpha: 0.96),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.96),
                                  const Color(0xFFFFF1F3)
                                      .withValues(alpha: 0.96),
                                ],
                        ),
                        border: Border.all(
                          color: aksen.withValues(alpha: dark ? 0.55 : 0.42),
                          width: 1.25,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: aksen.withValues(alpha: 0.28),
                            blurRadius: 22,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: aksen.withValues(alpha: 0.18),
                              border: Border.all(
                                color: aksen.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Icon(
                              Icons.notifications_active_rounded,
                              color: aksen,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.item.judul,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: warnaTeksUtama(context),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.item.pesan,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: warnaTeksSekunder(context),
                                    fontSize: 12,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: warnaTeksSekunder(context),
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
