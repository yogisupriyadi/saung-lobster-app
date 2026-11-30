import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:saunglobster/models/akun_pengguna.dart';
import 'package:saunglobster/services/notification_service.dart';

class ChatRoom {
  final String roomId;
  final String partnerUid;
  final String partnerName;
  final String partnerRole; // 'Petani' | 'Restoran'
  final String? partnerPhotoUrl;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final int unreadByAdmin;
  final int unreadByPartner;

  const ChatRoom({
    required this.roomId,
    required this.partnerUid,
    required this.partnerName,
    required this.partnerRole,
    this.partnerPhotoUrl,
    required this.lastMessage,
    this.lastMessageAt,
    this.unreadByAdmin = 0,
    this.unreadByPartner = 0,
  });

  factory ChatRoom.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    DateTime? parsedAt;
    final rawAt = d['lastMessageAt'];
    if (rawAt is Timestamp) {
      parsedAt = rawAt.toDate();
    } else if (rawAt is String) {
      parsedAt = DateTime.tryParse(rawAt);
    }

    final fallbackUid = doc.id.startsWith('room_')
        ? doc.id.substring(5)
        : doc.id;

    return ChatRoom(
      roomId: doc.id,
      partnerUid: (d['partnerUid'] as String?) ?? fallbackUid,
      partnerName: (d['partnerName'] as String?) ?? 'Mitra SaungLobster',
      partnerRole: (d['partnerRole'] as String?) ?? 'Restoran',
      partnerPhotoUrl: d['partnerPhotoUrl'] as String?,
      lastMessage: (d['lastMessage'] as String?) ?? '',
      lastMessageAt: parsedAt,
      unreadByAdmin: (d['unreadByAdmin'] as num?)?.toInt() ?? 0,
      unreadByPartner: (d['unreadByPartner'] as num?)?.toInt() ?? 0,
    );
  }
}

class ChatMessage {
  final String id;
  final String senderUid;
  final String senderRole;
  final String text;
  final String? imageUrl;
  final String? refTransaksiId;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.senderUid,
    required this.senderRole,
    required this.text,
    this.imageUrl,
    this.refTransaksiId,
    required this.createdAt,
  });

  factory ChatMessage.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data() ?? <String, dynamic>{};
    DateTime parsedCreated = DateTime.now();
    final rawCreated = d['createdAt'];
    if (rawCreated is Timestamp) {
      parsedCreated = rawCreated.toDate();
    } else if (rawCreated is String) {
      parsedCreated = DateTime.tryParse(rawCreated) ?? DateTime.now();
    }

    return ChatMessage(
      id: doc.id,
      senderUid: (d['senderUid'] as String?) ?? '',
      senderRole: (d['senderRole'] as String?) ?? '',
      text: (d['text'] as String?) ?? '',
      imageUrl: d['imageUrl'] as String?,
      refTransaksiId: d['refTransaksiId'] as String?,
      createdAt: parsedCreated,
    );
  }
}

class ChatService {
  ChatService._();

  static final ChatService instance = ChatService._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _roomsRef =>
      _db.collection('chat_rooms');

  /// Format ID deterministik Hub-and-Spoke: 1 mitra = 1 room permanen bersama Admin.
  static String roomIdForPartner(String partnerUid) => 'room_$partnerUid';

  final ValueNotifier<int> totalUnreadChat = ValueNotifier<int>(0);

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _adminUnreadSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _partnerUnreadSub;
  String? _watchedUid;
  String? _watchedRole;

  /// Memantau jumlah pesan belum dibaca secara real-time sesuai isolasi peran.
  void mulaiPantauUnread({
    required String uid,
    required String peran,
  }) {
    if (_watchedUid == uid && _watchedRole == peran) return;
    hentikanPantauUnread();

    _watchedUid = uid;
    _watchedRole = peran;

    if (peran == 'Admin') {
      _adminUnreadSub = _roomsRef.snapshots().listen(
        (snap) {
          int total = 0;
          for (final doc in snap.docs) {
            total += (doc.data()['unreadByAdmin'] as num?)?.toInt() ?? 0;
          }
          totalUnreadChat.value = total;
        },
        onError: (Object err) => debugPrint('Chat admin unread error: $err'),
      );
    } else {
      final roomId = roomIdForPartner(uid);
      _partnerUnreadSub = _roomsRef.doc(roomId).snapshots().listen(
        (doc) {
          if (!doc.exists || doc.data() == null) {
            totalUnreadChat.value = 0;
            return;
          }
          totalUnreadChat.value =
              (doc.data()!['unreadByPartner'] as num?)?.toInt() ?? 0;
        },
        onError: (Object err) => debugPrint('Chat partner unread error: $err'),
      );
    }
  }

  void hentikanPantauUnread() {
    _adminUnreadSub?.cancel();
    _partnerUnreadSub?.cancel();
    _adminUnreadSub = null;
    _partnerUnreadSub = null;
    _watchedUid = null;
    _watchedRole = null;
    totalUnreadChat.value = 0;
  }

  /// Stream daftar seluruh room percakapan untuk Admin (terbaru di atas).
  Stream<List<ChatRoom>> streamDaftarRoomAdmin() {
    return _roomsRef.snapshots().map((snap) {
      final list = snap.docs.map(ChatRoom.fromFirestore).toList()
        ..sort((a, b) {
          final ta = a.lastMessageAt ?? DateTime(2000);
          final tb = b.lastMessageAt ?? DateTime(2000);
          return tb.compareTo(ta);
        });
      return list;
    });
  }

  /// Stream pesan dalam room dengan `.orderBy('createdAt', descending: true).limit(30)`
  /// demi efisiensi kuota baca Spark Plan.
  Stream<List<ChatMessage>> streamPesan(String roomId, {int limit = 30}) {
    return _roomsRef
        .doc(roomId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(ChatMessage.fromFirestore).toList());
  }

  /// Memastikan dokumen `chat_rooms/room_{partnerUid}` sudah dibuat sebelum dibuka.
  Future<void> pastikanRoomAda({
    required String partnerUid,
    required String partnerName,
    required String partnerRole,
    String? partnerPhotoUrl,
  }) async {
    try {
      final roomRef = _roomsRef.doc(roomIdForPartner(partnerUid));
      final snap = await roomRef.get();
      if (!snap.exists) {
        await roomRef.set({
          'partnerUid': partnerUid,
          'partnerName': partnerName,
          'partnerRole': partnerRole,
          'partnerPhotoUrl': partnerPhotoUrl,
          'lastMessage': '',
          'lastMessageAt': FieldValue.serverTimestamp(),
          'unreadByAdmin': 0,
          'unreadByPartner': 0,
        });
      } else {
        final updates = <String, dynamic>{
          if (partnerName.trim().isNotEmpty) 'partnerName': partnerName.trim(),
          if (partnerPhotoUrl != null && partnerPhotoUrl.trim().isNotEmpty)
            'partnerPhotoUrl': partnerPhotoUrl.trim(),
        };
        if (updates.isNotEmpty) {
          await roomRef.set(updates, SetOptions(merge: true));
        }
      }
    } catch (e) {
      debugPrint('pastikanRoomAda skipped: $e');
    }
  }

  /// Mereset counter unread pihak yang sedang membuka room menjadi 0.
  Future<void> tandaiRoomDibaca({
    required String roomId,
    required bool isAdmin,
  }) async {
    try {
      final roomRef = _roomsRef.doc(roomId);
      final snap = await roomRef.get();
      if (!snap.exists) return;
      await roomRef.update({
        isAdmin ? 'unreadByAdmin' : 'unreadByPartner': 0,
      });
    } catch (e) {
      debugPrint('tandaiRoomDibaca skipped: $e');
    }
  }

  /// Mengirim pesan teks/foto Base64, memperbarui metadata room, dan mengirim notifikasi.
  Future<String?> kirimPesan({
    required String partnerUid,
    required String partnerName,
    required String partnerRole,
    String? partnerPhotoUrl,
    required AkunPengguna pengirim,
    required String text,
    String? imageUrl,
    String? refTransaksiId,
  }) async {
    final teksBersih = text.trim();
    final fotoBersih =
        (imageUrl != null && imageUrl.trim().isNotEmpty) ? imageUrl.trim() : null;

    if (teksBersih.isEmpty && fotoBersih == null) {
      return 'Tulis pesan atau pilih foto terlebih dahulu.';
    }

    try {
      final roomId = roomIdForPartner(partnerUid);
      final roomRef = _roomsRef.doc(roomId);
      final msgRef = roomRef.collection('messages').doc();
      final isPengirimAdmin = pengirim.peran == 'Admin';
      final cuplikan = teksBersih.isNotEmpty
          ? teksBersih
          : (refTransaksiId != null ? 'Foto ($refTransaksiId)' : '[Foto]');

      final batch = _db.batch();

      batch.set(msgRef, {
        'senderUid': pengirim.id,
        'senderRole': pengirim.peran,
        'text': teksBersih,
        'imageUrl': fotoBersih,
        'refTransaksiId': refTransaksiId,
        'createdAt': FieldValue.serverTimestamp(),
      });

      batch.set(
        roomRef,
        {
          'partnerUid': partnerUid,
          'partnerName': partnerName,
          'partnerRole': partnerRole,
          'partnerPhotoUrl': ?partnerPhotoUrl,
          'lastMessage': cuplikan,
          'lastMessageAt': FieldValue.serverTimestamp(),
          if (isPengirimAdmin) ...{
            'unreadByAdmin': 0,
            'unreadByPartner': FieldValue.increment(1),
          } else ...{
            'unreadByPartner': 0,
            'unreadByAdmin': FieldValue.increment(1),
          },
        },
        SetOptions(merge: true),
      );

      await batch.commit();

      // Kirim notifikasi real-time ke pihak lawan bicara
      if (isPengirimAdmin) {
        NotificationService.instance.kirimNotifikasi(
          targetUid: partnerUid,
          judul: 'Pesan dari Admin SaungLobster',
          pesan: cuplikan,
          tipe: 'chat',
        );
      } else {
        NotificationService.instance.kirimNotifikasi(
          targetRole: 'Admin',
          judul: 'Chat Baru: $partnerName ($partnerRole)',
          pesan: cuplikan,
          tipe: 'chat',
        );
      }

      return null;
    } catch (e) {
      return 'Gagal mengirim pesan: $e';
    }
  }
}
