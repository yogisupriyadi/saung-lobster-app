import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:saunglobster/models/akun_pengguna.dart';
import 'package:saunglobster/state/data_saung_lobster.dart';
import 'package:saunglobster/widgets/komponen_ui.dart';

class KelolaMemberPage extends StatefulWidget {
  const KelolaMemberPage({super.key});

  @override
  State<KelolaMemberPage> createState() => _KelolaMemberPageState();
}

class _KelolaMemberPageState extends State<KelolaMemberPage> {
  final _cariCtrl = TextEditingController();
  final _radiusCtrl = TextEditingController();
  String _filterPeran = 'Semua';
  double? _radiusDraft;
  bool _sedangSimpanRadius = false;
  int _refreshNonce = 0;

  @override
  void initState() {
    super.initState();
    final initialRadius = DataSaungLobster.instance.maxRadiusKm;
    _radiusDraft = initialRadius;
    _radiusCtrl.text = initialRadius.toStringAsFixed(0);
  }

  @override
  void dispose() {
    _cariCtrl.dispose();
    _radiusCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpanRadius() async {
    if (_sedangSimpanRadius) return;
    final parsed = double.tryParse(
      _radiusCtrl.text.trim().replaceAll(',', '.'),
    );
    final nilai = parsed ?? _radiusDraft ?? 50.0;
    if (nilai < 1 || nilai > 500) {
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Radius Tidak Valid',
        message: 'Masukkan batas radius layanan antara 1 km hingga 500 km.',
      );
      return;
    }

    setState(() => _sedangSimpanRadius = true);
    final err = await DataSaungLobster.instance.perbaruiRadiusLayanan(nilai);
    if (!mounted) return;
    setState(() {
      _sedangSimpanRadius = false;
      _radiusDraft = nilai;
      _radiusCtrl.text = nilai.toStringAsFixed(0);
    });

    await GlassFeedbackDialog.show(
      context,
      isSuccess: err == null,
      title: err == null ? 'Radius Layanan Disimpan' : 'Gagal Menyimpan Radius',
      message: err ??
          'Batas jangkauan layanan sekarang diperbarui menjadi ${nilai.toStringAsFixed(0)} km dari Gudang Utama.',
    );
  }

  Future<void> _verifikasiAkun(AkunPengguna member) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(member.id).update({
        'isVerified': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      await GlassFeedbackDialog.show(
        context,
        isSuccess: true,
        title: 'Akun Terverifikasi',
        message:
            '${member.nama} (${member.peran}) kini berstatus terverifikasi di SaungLobster.',
      );
    } catch (e) {
      if (!mounted) return;
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Gagal Memverifikasi',
        message: 'Tidak dapat memverifikasi akun: $e',
      );
    }
  }

  Future<void> _ubahStatusAktif(AkunPengguna member, bool aktifBaru) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(member.id).update({
        'isActive': aktifBaru,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      await GlassFeedbackDialog.show(
        context,
        isSuccess: true,
        title: aktifBaru ? 'Akun Diaktifkan' : 'Akun Ditangguhkan',
        message: aktifBaru
            ? 'Akun ${member.nama} kembali aktif dan dapat login.'
            : 'Akun ${member.nama} telah ditangguhkan sementara.',
      );
    } catch (e) {
      if (!mounted) return;
      await GlassFeedbackDialog.show(
        context,
        isSuccess: false,
        title: 'Gagal Mengubah Status',
        message: 'Tidak dapat memperbarui status akun: $e',
      );
    }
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
          'Kelola Member & Radius',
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
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              key: ValueKey('config_$_refreshNonce'),
              stream: FirebaseFirestore.instance
                  .collection('settings')
                  .doc('app_config')
                  .snapshots(),
              builder: (context, configSnap) {
                final configData = configSnap.data?.data();
                final radiusServer =
                    (configData?['maxRadiusKm'] as num?)?.toDouble() ??
                        DataSaungLobster.instance.maxRadiusKm;
                final gudangKota = (configData?['gudangKota'] as String?) ??
                    DataSaungLobster.instance.gudangKota;
                final gudangLat =
                    (configData?['gudangLat'] as num?)?.toDouble() ??
                        DataSaungLobster.instance.gudangLat;
                final gudangLng =
                    (configData?['gudangLng'] as num?)?.toDouble() ??
                        DataSaungLobster.instance.gudangLng;

                final sliderVal =
                    (_radiusDraft ?? radiusServer).clamp(5.0, 150.0);

                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  key: ValueKey('users_$_refreshNonce'),
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .snapshots(),
                  builder: (context, usersSnap) {
                    if (usersSnap.connectionState == ConnectionState.waiting) {
                      return Padding(
                        padding: EdgeInsets.only(top: topPad),
                        child: const GlassSkeletonList(itemCount: 5),
                      );
                    }

                    if (usersSnap.hasError) {
                      return Padding(
                        padding: EdgeInsets.only(top: topPad),
                        child: GlassErrorStateCard(
                          message:
                              'Gagal memuat daftar member dari Firestore. Periksa koneksi lalu coba lagi.',
                          onRetry: () => setState(() => _refreshNonce++),
                        ),
                      );
                    }

                    final semuaMember = (usersSnap.data?.docs ?? [])
                        .map(AkunPengguna.fromFirestore)
                        .where((u) => u.peran != 'Admin')
                        .toList()
                      ..sort((a, b) {
                        final ta = a.createdAt ?? DateTime(2000);
                        final tb = b.createdAt ?? DateTime(2000);
                        return tb.compareTo(ta);
                      });

                    final totalPetani =
                        semuaMember.where((u) => u.peran == 'Petani').length;
                    final totalRestoran =
                        semuaMember.where((u) => u.peran == 'Restoran').length;
                    final menungguVerif =
                        semuaMember.where((u) => !u.isVerified).length;

                    final q = _cariCtrl.text.trim().toLowerCase();
                    final hasilFilter = semuaMember.where((u) {
                      final cocokRole = _filterPeran == 'Semua' ||
                          u.peran == _filterPeran;
                      final cocokTeks = q.isEmpty ||
                          u.nama.toLowerCase().contains(q) ||
                          u.email.toLowerCase().contains(q) ||
                          u.kota.toLowerCase().contains(q);
                      return cocokRole && cocokTeks;
                    }).toList();

                    return RefreshIndicator(
                      color: merah,
                      onRefresh: () async {
                        setState(() => _refreshNonce++);
                        await Future<void>.delayed(
                          const Duration(milliseconds: 300),
                        );
                      },
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(18, topPad, 18, 36),
                        children: [
                          // 1. KARTU PENGATURAN RADIUS LAYANAN
                          GlassCard(
                            padding: const EdgeInsets.all(18),
                            borderRadius: 24,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        color: merah.withValues(alpha: 0.16),
                                        border: Border.all(
                                          color: merah.withValues(alpha: 0.45),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.radar_rounded,
                                        color: merah,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Pengaturan Radius Layanan',
                                            style: TextStyle(
                                              color: teksUtama,
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Gudang Utama: $gudangKota • Aktif: ${radiusServer.toStringAsFixed(0)} km',
                                            style: TextStyle(
                                              color: teksSekunder,
                                              fontSize: 11.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    badgeStatus(
                                      context,
                                      '${sliderVal.toStringAsFixed(0)} km',
                                      merah,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    activeTrackColor: merah,
                                    inactiveTrackColor:
                                        merah.withValues(alpha: 0.22),
                                    thumbColor: merah,
                                    overlayColor: merah.withValues(alpha: 0.16),
                                  ),
                                  child: Slider(
                                    value: sliderVal,
                                    min: 5,
                                    max: 150,
                                    divisions: 29,
                                    label: '${sliderVal.toStringAsFixed(0)} km',
                                    onChanged: (v) {
                                      setState(() {
                                        _radiusDraft = v;
                                        _radiusCtrl.text = v.toStringAsFixed(0);
                                      });
                                    },
                                  ),
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _radiusCtrl,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                        style: TextStyle(color: teksUtama),
                                        onChanged: (val) {
                                          final p = double.tryParse(
                                            val.trim().replaceAll(',', '.'),
                                          );
                                          if (p != null) {
                                            setState(() => _radiusDraft = p);
                                          }
                                        },
                                        decoration: glassInputDecoration(
                                          context,
                                          label: 'Batas Radius (km)',
                                          icon: Icons.straighten_rounded,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    SizedBox(
                                      width: 142,
                                      child: GlassPrimaryButton(
                                        label: 'Simpan Radius',
                                        isLoading: _sedangSimpanRadius,
                                        onPressed: _sedangSimpanRadius
                                            ? null
                                            : _simpanRadius,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // 2. RINGKASAN STATISTIK MEMBER
                          Row(
                            children: [
                              Expanded(
                                child: GlassStatCard(
                                  judul: 'Total Petani',
                                  nilai: '$totalPetani',
                                  ikon: Icons.agriculture_rounded,
                                  warna: hijau,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: GlassStatCard(
                                  judul: 'Total Restoran',
                                  nilai: '$totalRestoran',
                                  ikon: Icons.storefront_rounded,
                                  warna: emas,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: GlassStatCard(
                                  judul: 'Perlu Verif',
                                  nilai: '$menungguVerif',
                                  ikon: Icons.verified_user_outlined,
                                  warna: merah,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          judulBagian(context, 'Daftar Member Terdaftar'),

                          // 3. PENCARIAN & FILTER CHIP
                          TextField(
                            controller: _cariCtrl,
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(color: teksUtama),
                            decoration: glassInputDecoration(
                              context,
                              label: 'Cari nama, email, atau kota...',
                              icon: Icons.search_rounded,
                              suffixIcon: _cariCtrl.text.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        _cariCtrl.clear();
                                        setState(() {});
                                      },
                                      icon: Icon(
                                        Icons.close_rounded,
                                        color: teksSekunder,
                                        size: 18,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            children: ['Semua', 'Petani', 'Restoran'].map((p) {
                              return FilterChip(
                                label: Text(p),
                                selected: _filterPeran == p,
                                onSelected: (_) =>
                                    setState(() => _filterPeran = p),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),

                          if (hasilFilter.isEmpty)
                            GlassCard(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.people_outline_rounded,
                                    color: teksSekunder,
                                    size: 38,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Belum ada akun member yang cocok.',
                                    style: TextStyle(
                                      color: teksUtama,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Coba ubah kata kunci pencarian atau filter peran.',
                                    style: TextStyle(
                                      color: teksSekunder,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ...hasilFilter.map((member) {
                              final jarakKm = DataSaungLobster.instance
                                  .hitungJarakKm(
                                gudangLat,
                                gudangLng,
                                member.latitude,
                                member.longitude,
                              );
                              final dalamJangkauan = jarakKm <= radiusServer;
                              final warnaRole =
                                  member.peran == 'Petani' ? hijau : emas;

                              return GlassCard(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(16),
                                borderRadius: 22,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        GlassAvatar(akun: member, radius: 24),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      member.nama,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: teksUtama,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 15,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  badgeStatus(
                                                    context,
                                                    member.peran,
                                                    warnaRole,
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                member.email,
                                                style: TextStyle(
                                                  color: teksSekunder,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'WA: ${member.noHp}',
                                                style: TextStyle(
                                                  color: teksSekunder,
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      '${member.alamat} (${member.kota})',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: teksUtama,
                                        fontSize: 12,
                                        height: 1.35,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        badgeStatus(
                                          context,
                                          '${jarakKm.toStringAsFixed(1)} km • ${dalamJangkauan ? 'Dalam Jangkauan' : 'Di Luar Radius'}',
                                          dalamJangkauan ? hijau : merah,
                                        ),
                                        badgeStatus(
                                          context,
                                          member.isActive
                                              ? 'Aktif'
                                              : 'Nonaktif',
                                          member.isActive ? hijau : merah,
                                        ),
                                        badgeStatus(
                                          context,
                                          member.isVerified
                                              ? 'Terverifikasi'
                                              : 'Belum Verifikasi',
                                          member.isVerified ? hijau : emas,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Divider(
                                      height: 1,
                                      color: teksSekunder.withValues(
                                        alpha: 0.18,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        if (!member.isVerified)
                                          Expanded(
                                            child: OutlinedButton.icon(
                                              onPressed: () =>
                                                  _verifikasiAkun(member),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: hijau,
                                                side: BorderSide(
                                                  color: hijau.withValues(
                                                    alpha: 0.65,
                                                  ),
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                ),
                                              ),
                                              icon: const Icon(
                                                Icons.verified_rounded,
                                                size: 16,
                                              ),
                                              label: const Text(
                                                'Verifikasi Akun',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          )
                                        else
                                          Expanded(
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.verified_rounded,
                                                  color: hijau,
                                                  size: 16,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  'Terverifikasi',
                                                  style: TextStyle(
                                                    color: teksSekunder,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        const SizedBox(width: 10),
                                        Text(
                                          member.isActive
                                              ? 'Aktif'
                                              : 'Tangguhkan',
                                          style: TextStyle(
                                            color: member.isActive
                                                ? hijau
                                                : merah,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Switch(
                                          value: member.isActive,
                                          activeThumbColor: hijau,
                                          onChanged: (val) =>
                                              _ubahStatusAktif(member, val),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    );
                  },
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
