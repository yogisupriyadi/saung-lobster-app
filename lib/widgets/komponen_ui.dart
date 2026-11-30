import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';
import 'package:saunglobster/models/akun_pengguna.dart';
import 'package:saunglobster/state/data_saung_lobster.dart';

const merah = Color(0xFFE63946);
const merahTua = Color(0xFF9E1B24);
const latarGelap = Color(0xFF0B0507);
const latarTerang = Color(0xFFFFF5F6);
const hijau = Color(0xFF22B573);
const emas = Color(0xFFF4A216);

const List<List<Color>> presetWarnaAvatar = [
  [Color(0xFFE63946), Color(0xFF8B1520)],
  [Color(0xFF22B573), Color(0xFF136F4A)],
  [Color(0xFFFF7B54), Color(0xFFB83B24)],
  [Color(0xFF3A86FF), Color(0xFF1D4E89)],
  [Color(0xFF9D4EDD), Color(0xFF5A189A)],
];

// Helper warna adaptif Gelap / Terang
bool isTemaGelap(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color warnaTeksUtama(BuildContext context) =>
    isTemaGelap(context) ? Colors.white : const Color(0xFF1F1215);

Color warnaTeksSekunder(BuildContext context) =>
    isTemaGelap(context) ? Colors.white70 : const Color(0xFF6B4F55);

Color warnaModalSheet(BuildContext context) =>
    isTemaGelap(context) ? const Color(0xFF190B0E) : const Color(0xFFFFF8F9);

Color warnaDropdownMenu(BuildContext context) =>
    isTemaGelap(context) ? const Color(0xFF230E12) : Colors.white;

/// Latar belakang adaptif Liquid Crimson (Dark & Light Mode)
class LiquidBackground extends StatelessWidget {
  final Widget child;

  const LiquidBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = isTemaGelap(context);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [
                  Color(0xFF19070B),
                  Color(0xFF0C0507),
                  Color(0xFF1A080C),
                ]
              : const [
                  Color(0xFFFFF1F2),
                  Color(0xFFFFFBFB),
                  Color(0xFFFFECEF),
                ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -80,
            right: -60,
            child: _bolaCahaya(
              270,
              const Color(0xFFFF4D5A).withValues(alpha: dark ? 0.38 : 0.24),
            ),
          ),
          Positioned(
            top: 290,
            left: -95,
            child: _bolaCahaya(
              250,
              const Color(0xFFD62828).withValues(alpha: dark ? 0.26 : 0.16),
            ),
          ),
          Positioned(
            bottom: -70,
            right: -50,
            child: _bolaCahaya(
              240,
              const Color(0xFFFF758F).withValues(alpha: dark ? 0.22 : 0.22),
            ),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }

  Widget _bolaCahaya(double ukuran, Color warnaPusat) {
    return IgnorePointer(
      child: Container(
        width: ukuran,
        height: ukuran,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [warnaPusat, warnaPusat.withValues(alpha: 0.0)],
            stops: const [0.1, 1.0],
          ),
        ),
      ),
    );
  }
}

/// Efek buram memudar natural di bagian atas layar (di balik AppBar seperti video referensi)
class TopHeaderFade extends StatelessWidget {
  final double height;

  const TopHeaderFade({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    final dark = isTemaGelap(context);
    final base = dark ? const Color(0xFF0D0507) : const Color(0xFFFFF4F5);

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: height + 18,
      child: IgnorePointer(
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    base.withValues(alpha: 0.92),
                    base.withValues(alpha: 0.64),
                    base.withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.62, 1.0],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu Liquid Glass adaptif untuk Mode Gelap dan Mode Terang.
/// Secara default menggunakan permukaan kaca ringan + gradient + subtle border
/// yang dibungkus `RepaintBoundary` agar scroll `ListView`/`GridView` tetap
/// mulus 60fps di perangkat kelas menengah. Set `enableBlur: true` hanya untuk
/// elemen melayang/khusus yang memang membutuhkan `BackdropFilter`.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final double blur;
  final bool enableBlur;
  final Color? tintColor;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderRadius = 22,
    this.blur = 16,
    this.enableBlur = false,
    this.tintColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = isTemaGelap(context);
    final radius = BorderRadius.circular(borderRadius);

    final List<Color> gradColors;
    final Color borderColor;
    final Color shadowColor;

    if (tintColor != null) {
      gradColors = dark
          ? [
              tintColor!.withValues(alpha: enableBlur ? 0.34 : 0.42),
              Color.lerp(tintColor!, const Color(0xFF190A0F), 0.55)!
                  .withValues(alpha: enableBlur ? 0.16 : 0.52),
            ]
          : [
              tintColor!.withValues(alpha: 0.90),
              Color.lerp(tintColor!, merahTua, 0.35)!.withValues(alpha: 0.85),
            ];
      borderColor = Colors.white.withValues(alpha: dark ? 0.24 : 0.45);
      shadowColor = tintColor!.withValues(alpha: dark ? 0.22 : 0.20);
    } else if (dark) {
      gradColors = enableBlur
          ? [
              Colors.white.withValues(alpha: 0.12),
              Colors.white.withValues(alpha: 0.04),
            ]
          : [
              const Color(0xFF28161C).withValues(alpha: 0.78),
              const Color(0xFF180C10).withValues(alpha: 0.72),
            ];
      borderColor = Colors.white.withValues(alpha: 0.17);
      shadowColor = Colors.black.withValues(alpha: 0.24);
    } else {
      gradColors = enableBlur
          ? [
              Colors.white.withValues(alpha: 0.86),
              Colors.white.withValues(alpha: 0.62),
            ]
          : [
              Colors.white.withValues(alpha: 0.92),
              const Color(0xFFFFF5F6).withValues(alpha: 0.84),
            ];
      borderColor = Colors.white.withValues(alpha: 0.95);
      shadowColor = merah.withValues(alpha: 0.08);
    }

    final Widget surface = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradColors,
        ),
        border: Border.all(color: borderColor, width: 1.05),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: enableBlur ? 18 : 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );

    Widget panel = enableBlur
        ? ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: surface,
            ),
          )
        : surface;

    if (onTap != null) {
      panel = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          splashColor: merah.withValues(alpha: 0.16),
          highlightColor: merah.withValues(alpha: 0.06),
          child: panel,
        ),
      );
    }

    panel = RepaintBoundary(child: panel);

    if (margin != null) {
      return Padding(padding: margin!, child: panel);
    }
    return panel;
  }
}

/// Tombol utama merah berkilau dengan dukungan animasi loading kaca halus
class GlassPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color warna;
  final bool isLoading;

  const GlassPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.warna = merah,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final aktif = onPressed != null && !isLoading;
    final gelapWarna = Color.lerp(warna, Colors.black, 0.25)!;

    final List<Color> gradColors;
    if (isLoading) {
      gradColors = [
        warna.withValues(alpha: 0.75),
        gelapWarna.withValues(alpha: 0.75),
      ];
    } else if (aktif) {
      gradColors = [warna, gelapWarna];
    } else {
      gradColors = [
        warna.withValues(alpha: 0.42),
        gelapWarna.withValues(alpha: 0.42),
      ];
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradColors,
        ),
        border: Border.all(
          color: Colors.white.withValues(
            alpha: aktif ? 0.34 : (isLoading ? 0.26 : 0.16),
          ),
        ),
        boxShadow: (aktif || isLoading)
            ? [
                BoxShadow(
                  color: warna.withValues(alpha: isLoading ? 0.22 : 0.34),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: aktif ? onPressed : null,
          borderRadius: BorderRadius.circular(18),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isLoading) ...[
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ] else if (icon != null) ...[
                    Icon(icon, color: Colors.white, size: 19),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      isLoading ? 'Memproses...' : label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol bulat toggle Tema Siang (Matahari) / Malam (Bulan) dengan animasi putar
class ThemeToggleButton extends StatelessWidget {
  final double size;

  const ThemeToggleButton({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: DataSaungLobster.instance,
      builder: (context, _) {
        final dark = DataSaungLobster.instance.isDarkMode;

        return Tooltip(
          message: dark ? 'Ubah ke Mode Terang' : 'Ubah ke Mode Gelap',
          child: GestureDetector(
            onTap: DataSaungLobster.instance.toggleTheme,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: dark
                      ? [
                          const Color(0xFF2D1920),
                          const Color(0xFF1A0D12),
                        ]
                      : [
                          const Color(0xFFFFE082),
                          const Color(0xFFFFB703),
                        ],
                ),
                border: Border.all(
                  color: dark
                      ? Colors.white.withValues(alpha: 0.25)
                      : Colors.white.withValues(alpha: 0.9),
                  width: 1.3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (dark ? merah : emas).withValues(alpha: 0.32),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                transitionBuilder: (child, anim) => RotationTransition(
                  turns: Tween(begin: 0.75, end: 1.0).animate(anim),
                  child: ScaleTransition(scale: anim, child: child),
                ),
                child: Icon(
                  dark ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                  key: ValueKey(dark),
                  size: size * 0.52,
                  color: dark ? const Color(0xFFFFD166) : Colors.white,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Avatar kaca profil
class GlassAvatar extends StatelessWidget {
  final AkunPengguna? akun;
  final double radius;
  final VoidCallback? onTap;

  const GlassAvatar({
    super.key,
    required this.akun,
    this.radius = 20,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final idx = (akun?.avatarColorIndex ?? 0) % presetWarnaAvatar.length;
    final warna = presetWarnaAvatar[idx];
    final foto = akun?.photoUrl;

    final Widget isi = Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: warna,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.55),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: warna.first.withValues(alpha: 0.35),
            blurRadius: 12,
          ),
        ],
      ),
      child: ClipOval(
        child: (foto != null && foto.isNotEmpty)
            ? AdaptivePhotoView(
                source: foto,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                errorWidget: _teksInisial(),
              )
            : _teksInisial(),
      ),
    );

    if (onTap != null) return GestureDetector(onTap: onTap, child: isi);
    return isi;
  }

  Widget _teksInisial() {
    return Center(
      child: Text(
        akun?.inisial ?? 'SL',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.72,
        ),
      ),
    );
  }
}

/// Item navigasi bawah
class GlassNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const GlassNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

/// Aksi cepat di dalam bar morphing tombol bulat kanan
class GlassQuickAction {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const GlassQuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}
class LiquidGlassNavOverlay extends StatefulWidget {
  final PageController pageController;
  final int selectedIndex;
  final List<GlassNavItem> items;
  final ValueChanged<int> onTap;
  final IconData actionIcon;
  final String actionTooltip;
  final List<GlassQuickAction> quickActions;

  const LiquidGlassNavOverlay({
    super.key,
    required this.pageController,
    required this.selectedIndex,
    required this.items,
    required this.onTap,
    required this.actionIcon,
    required this.actionTooltip,
    required this.quickActions,
  });

  @override
  State<LiquidGlassNavOverlay> createState() => _LiquidGlassNavOverlayState();
}

class _LiquidGlassNavOverlayState extends State<LiquidGlassNavOverlay> {
  bool _isDragging = false;
  double? _dragPage;
  bool _menuTerbuka = false;
  bool _tombolDitekan = false;

  void _updateDrag(double localDx, double maxWidth) {
    final itemW = maxWidth / widget.items.length;
    final pos = ((localDx - itemW / 2) / itemW)
        .clamp(0.0, (widget.items.length - 1).toDouble());
    setState(() {
      _isDragging = true;
      _dragPage = pos;
    });
  }

  void _finishDrag() {
    if (!_isDragging) return;
    final target = (_dragPage ?? widget.selectedIndex.toDouble())
        .round()
        .clamp(0, widget.items.length - 1);
    setState(() {
      _isDragging = false;
      _dragPage = null;
    });
    widget.onTap(target);
  }

  @override
  Widget build(BuildContext context) {
    final dark = isTemaGelap(context);
    final bottomInset = MediaQuery.of(context).padding.bottom;

    final List<Color> pillColors = dark
        ? [
            const Color(0xFF28191D).withValues(alpha: 0.90),
            const Color(0xFF140B0E).withValues(alpha: 0.94),
          ]
        : [
            Colors.white.withValues(alpha: 0.92),
            const Color(0xFFFFF1F2).withValues(alpha: 0.94),
          ];

    final Color pillBorder = dark
        ? Colors.white.withValues(alpha: 0.22)
        : merah.withValues(alpha: 0.20);

    final Color inactiveText =
        dark ? Colors.white60 : const Color(0xFF7B5A61);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned(
            left: 16,
            right: 90, // 16 margin + 62 tombol bulat + 12 jarak
            bottom: 14 + bottomInset,
            height: 64,
            child: LayoutBuilder(
              builder: (context, c) {
                final totalW = c.maxWidth;
                final itemW = totalW / widget.items.length;

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (d) =>
                      _updateDrag(d.localPosition.dx, totalW),
                  onHorizontalDragUpdate: (d) =>
                      _updateDrag(d.localPosition.dx, totalW),
                  onHorizontalDragEnd: (_) => _finishDrag(),
                  onHorizontalDragCancel: _finishDrag,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(36),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(36),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: pillColors,
                                ),
                                border: Border.all(
                                  color: pillBorder,
                                  width: 1.15,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: dark ? 0.45 : 0.14,
                                    ),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      AnimatedBuilder(
                        animation: widget.pageController,
                        builder: (context, _) {
                          double current = widget.selectedIndex.toDouble();
                          if (_isDragging && _dragPage != null) {
                            current = _dragPage!;
                          } else if (widget.pageController.hasClients &&
                              widget.pageController.position
                                  .hasContentDimensions) {
                            current = (widget.pageController.page ??
                                    widget.selectedIndex.toDouble())
                                .clamp(0.0, (widget.items.length - 1).toDouble());
                          }

                          final frac = current - current.floor();
                          final stretch = math.sin(frac * math.pi);
                          final extraDrag = _isDragging ? 10.0 : 0.0;
                          final lensW =
                              itemW + (itemW * 0.24 * stretch) + extraDrag;
                          final centerX = (current + 0.5) * itemW;
                          final left = (centerX - lensW / 2).clamp(
                            _isDragging ? -6.0 : 4.0,
                            totalW - lensW + (_isDragging ? 6.0 : -4.0),
                          );
                          final vOverflow =
                              _isDragging ? -7.0 : (4.0 + 1.5 * stretch);

                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AnimatedPositioned(
                                duration: _isDragging
                                    ? const Duration(milliseconds: 45)
                                    : const Duration(milliseconds: 180),
                                curve: Curves.easeOutCubic,
                                left: left,
                                top: vOverflow,
                                bottom: vOverflow,
                                width: lensW,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(34),
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: _isDragging
                                          ? [
                                              merah.withValues(alpha: 0.44),
                                              Colors.white.withValues(
                                                alpha: dark ? 0.20 : 0.45,
                                              ),
                                            ]
                                          : [
                                              merah.withValues(alpha: 0.92),
                                              merahTua.withValues(alpha: 0.80),
                                            ],
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: _isDragging ? 0.65 : 0.36,
                                      ),
                                      width: _isDragging ? 1.5 : 1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: merah.withValues(
                                          alpha: _isDragging ? 0.48 : 0.36,
                                        ),
                                        blurRadius: _isDragging ? 20 : 14,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned.fill(
                                child: Row(
                                  children: List.generate(widget.items.length, (
                                    i,
                                  ) {
                                    final item = widget.items[i];
                                    final kedekatan = (1.0 - (current - i).abs())
                                        .clamp(0.0, 1.0);
                                    final aktif = kedekatan > 0.5;
                                    final warnaIkon = Color.lerp(
                                      inactiveText,
                                      _isDragging && !dark
                                          ? merahTua
                                          : Colors.white,
                                      kedekatan,
                                    );

                                    return Expanded(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => widget.onTap(i),
                                        child: Transform.scale(
                                          scale: 0.94 +
                                              (0.14 *
                                                  kedekatan *
                                                  (_isDragging ? 1.3 : 0.7)),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                aktif
                                                    ? item.selectedIcon
                                                    : item.icon,
                                                size: 20,
                                                color: warnaIkon,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                item.label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: aktif
                                                      ? FontWeight.bold
                                                      : FontWeight.w500,
                                                  color: warnaIkon,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: _menuTerbuka ? 1.0 : 0.0),
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) {
              if (t <= 0.01) return const SizedBox.shrink();
              return Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _menuTerbuka = false),
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(
                        sigmaX: 16 * t,
                        sigmaY: 16 * t,
                      ),
                      child: Container(
                        color: (dark ? Colors.black : const Color(0xFF280F14))
                            .withValues(alpha: (dark ? 0.56 : 0.34) * t),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),

          Positioned(
            right: 16,
            bottom: 14 + bottomInset,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.0, end: _menuTerbuka ? 1.0 : 0.0),
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutBack,
                  builder: (context, t, _) {
                    final clampedT = t.clamp(0.0, 1.0);
                    if (clampedT <= 0.01) return const SizedBox.shrink();

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(widget.quickActions.length, (i) {
                        final act = widget.quickActions[i];
                        final reverseIdx = widget.quickActions.length - 1 - i;
                        final dy = (1.0 - t) * (18.0 + reverseIdx * 10.0);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 11),
                          child: Transform.translate(
                            offset: Offset(0, dy),
                            child: Transform.scale(
                              scale: 0.84 + (0.16 * clampedT),
                              alignment: Alignment.bottomRight,
                              child: Opacity(
                                opacity: clampedT,
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() => _menuTerbuka = false);
                                    act.onTap();
                                  },
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(28),
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                        sigmaX: 20,
                                        sigmaY: 20,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.fromLTRB(
                                          18,
                                          10,
                                          10,
                                          10,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(28),
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: pillColors,
                                          ),
                                          border: Border.all(
                                            color: Colors.white.withValues(
                                              alpha: dark ? 0.28 : 0.9,
                                            ),
                                            width: 1.15,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: dark ? 0.42 : 0.16,
                                              ),
                                              blurRadius: 18,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              act.label,
                                              style: TextStyle(
                                                color: warnaTeksUtama(context),
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Container(
                                              width: 36,
                                              height: 36,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                gradient: const LinearGradient(
                                                  colors: [merah, merahTua],
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: merah.withValues(
                                                      alpha: 0.35,
                                                    ),
                                                    blurRadius: 8,
                                                  ),
                                                ],
                                              ),
                                              child: Icon(
                                                act.icon,
                                                color: Colors.white,
                                                size: 18,
                                              ),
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
                        );
                      }),
                    );
                  },
                ),

                const SizedBox(height: 2),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (_) => setState(() => _tombolDitekan = true),
                  onTapCancel: () => setState(() => _tombolDitekan = false),
                  onTapUp: (_) {
                    setState(() {
                      _tombolDitekan = false;
                      _menuTerbuka = !_menuTerbuka;
                    });
                  },
                  child: AnimatedScale(
                    scale: _tombolDitekan ? 0.88 : (_menuTerbuka ? 1.05 : 1.0),
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOutBack,
                    child: Tooltip(
                      message: _menuTerbuka ? 'Tutup' : widget.actionTooltip,
                      child: ClipOval(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: _menuTerbuka
                                    ? [
                                        const Color(0xFF2B161B),
                                        const Color(0xFF15090C),
                                      ]
                                    : [
                                        merah.withValues(alpha: 0.94),
                                        merahTua.withValues(alpha: 0.86),
                                      ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.38),
                                width: 1.25,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: (_menuTerbuka ? Colors.black : merah)
                                      .withValues(alpha: 0.42),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 240),
                              transitionBuilder: (child, anim) =>
                                  RotationTransition(
                                turns: Tween(begin: 0.75, end: 1.0)
                                    .animate(anim),
                                child: ScaleTransition(scale: anim, child: child),
                              ),
                              child: Icon(
                                _menuTerbuka
                                    ? Icons.close_rounded
                                    : widget.actionIcon,
                                key: ValueKey(_menuTerbuka),
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
/// Grafik Batang Analitik Kaca Adaptif
class GlassBarChart extends StatelessWidget {
  final String judul;
  final String subjudul;
  final Map<String, double> data;
  final String satuan;
  final Color warnaBar;

  const GlassBarChart({
    super.key,
    required this.judul,
    required this.subjudul,
    required this.data,
    this.satuan = 'kg',
    this.warnaBar = merah,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = data.values.isEmpty
        ? 1.0
        : data.values.reduce((a, b) => a > b ? a : b);
    final pembagi = maxVal <= 0 ? 1.0 : maxVal;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                judul,
                style: TextStyle(
                  color: warnaTeksUtama(context),
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              Text(
                subjudul,
                style: TextStyle(
                  color: warnaTeksSekunder(context),
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (data.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Belum ada data analitik.',
                  style: TextStyle(
                    color: warnaTeksSekunder(context),
                    fontSize: 12,
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: 128,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: data.entries.map((e) {
                  final rasio = (e.value / pembagi).clamp(0.06, 1.0);
                  final labelSingkat = e.key
                      .replaceAll('Lobster ', '')
                      .replaceAll('Inch', '"');
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '${e.value.toStringAsFixed(1)} $satuan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: warnaTeksUtama(context),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 420),
                                curve: Curves.easeOutCubic,
                                width: double.infinity,
                                height: 78 * rasio,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      warnaBar,
                                      warnaBar.withValues(alpha: 0.28),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.35),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            labelSingkat,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: warnaTeksSekunder(context),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

/// Kartu KPI Mini Liquid Glass Adaptif (Bebas Overflow)
class GlassStatCard extends StatelessWidget {
  final String judul;
  final String nilai;
  final IconData ikon;
  final Color warna;

  const GlassStatCard({
    super.key,
    required this.judul,
    required this.nilai,
    required this.ikon,
    required this.warna,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      borderRadius: 20,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: warna.withValues(alpha: 0.42)),
            ),
            child: Icon(ikon, color: warna, size: 17),
          ),
          const SizedBox(height: 7),
          Text(
            nilai,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: warnaTeksUtama(context),
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            judul,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: warnaTeksSekunder(context), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

/// Dekorasi input Liquid Glass adaptif (Dark & Light) dengan keenam border membulat 18px
InputDecoration glassInputDecoration(
  BuildContext context, {
  required String label,
  String? hint,
  IconData? icon,
  Widget? suffixIcon,
}) {
  final dark = isTemaGelap(context);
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

  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: TextStyle(color: warnaTeksSekunder(context), fontSize: 13),
    floatingLabelStyle: TextStyle(
      color: dark ? const Color(0xFFFF858D) : merah,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    hintStyle: TextStyle(
      color: warnaTeksSekunder(context).withValues(alpha: 0.52),
      fontSize: 13,
    ),
    prefixIcon: icon != null
        ? Icon(icon, color: warnaTeksSekunder(context), size: 19)
        : null,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: dark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.72),
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    border: normalBorder,
    enabledBorder: normalBorder,
    focusedBorder: focusedBorder,
    disabledBorder: disabledBorder,
    errorBorder: errorBorder,
    focusedErrorBorder: focusedBorder,
  );
}

Widget kartuMenu(
  BuildContext context, {
  required IconData ikon,
  required String judul,
  required String keterangan,
  Color warna = merah,
  VoidCallback? onTap,
}) {
  return GlassCard(
    padding: const EdgeInsets.all(14),
    borderRadius: 18,
    onTap: onTap,
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: warna.withValues(alpha: 0.18),
            border: Border.all(color: warna.withValues(alpha: 0.42)),
          ),
          child: Icon(ikon, color: warna, size: 21),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                judul,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: warnaTeksUtama(context),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                keterangan,
                style: TextStyle(
                  color: warnaTeksSekunder(context),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        if (onTap != null)
          Icon(
            Icons.chevron_right_rounded,
            color: warnaTeksSekunder(context),
          ),
      ],
    ),
  );
}

Widget judulBagian(BuildContext context, String teks) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 11, top: 8),
    child: Text(
      teks,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: warnaTeksUtama(context),
        letterSpacing: 0.2,
      ),
    ),
  );
}

Widget badgeStatus(BuildContext context, String teks, Color warna) {
  final dark = isTemaGelap(context);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: warna.withValues(alpha: dark ? 0.18 : 0.13),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: warna.withValues(alpha: 0.55)),
    ),
    child: Text(
      teks,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        color: dark
            ? Color.lerp(warna, Colors.white, 0.35)
            : Color.lerp(warna, Colors.black, 0.25),
      ),
    ),
  );
}

/// Badge centang biru "Terverifikasi" untuk akun dengan `isVerified == true`
Widget badgeTerverifikasi(
  BuildContext context, {
  bool onColoredBanner = false,
}) {
  const biruVerif = Color(0xFF3A86FF);
  final dark = isTemaGelap(context);

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: onColoredBanner
          ? Colors.white.withValues(alpha: 0.22)
          : biruVerif.withValues(alpha: dark ? 0.22 : 0.14),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: onColoredBanner
            ? Colors.white.withValues(alpha: 0.55)
            : biruVerif.withValues(alpha: 0.55),
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.verified_rounded,
          size: 13.5,
          color: onColoredBanner ? const Color(0xFF90E0EF) : biruVerif,
        ),
        const SizedBox(width: 4),
        Text(
          'Terverifikasi',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: onColoredBanner
                ? Colors.white
                : (dark ? const Color(0xFF90C2FF) : const Color(0xFF1D4E89)),
          ),
        ),
      ],
    ),
  );
}

/// Badge status jatuh tempo otomatis untuk tagihan Tempo belum lunas:
/// Menunggu (kuning), Segera Jatuh Tempo <= 2 hari (oranye), Lewat Jatuh Tempo (merah)
Widget? badgeStatusJatuhTempo(
  BuildContext context,
  DateTime? jatuhTempo,
  bool isLunas,
) {
  if (isLunas || jatuhTempo == null) return null;
  final now = DateTime.now();
  if (now.isAfter(jatuhTempo)) {
    return badgeStatus(context, 'Lewat Jatuh Tempo', merah);
  }
  final sisa = jatuhTempo.difference(now);
  if (sisa.inHours <= 48) {
    return badgeStatus(
      context,
      'Segera Jatuh Tempo',
      const Color(0xFFFF7B00),
    );
  }
  return badgeStatus(context, 'Menunggu Tempo', emas);
}

/// Kapsul geser Liquid Glass ("Slide to Confirm") untuk aksi krusial
class GlassSlideToConfirm extends StatefulWidget {
  final String label;
  final Future<void> Function() onConfirmed;
  final Color? accentColor;
  final bool isLoading;

  const GlassSlideToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.accentColor,
    this.isLoading = false,
  });

  @override
  State<GlassSlideToConfirm> createState() => _GlassSlideToConfirmState();
}

class _GlassSlideToConfirmState extends State<GlassSlideToConfirm>
    with SingleTickerProviderStateMixin {
  late final AnimationController _resetController;
  Animation<double>? _resetAnim;
  double _fraction = 0.0;
  bool _sedangMemproses = false;
  bool _terkonfirmasi = false;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addListener(() {
        if (_resetAnim != null && mounted) {
          setState(() => _fraction = _resetAnim!.value);
        }
      });
  }

  @override
  void dispose() {
    _resetController.stop();
    _resetController.dispose();
    super.dispose();
  }

  void _pantulKembali() {
    if (!mounted) return;
    _resetAnim = Tween<double>(begin: _fraction, end: 0.0).animate(
      CurvedAnimation(parent: _resetController, curve: Curves.elasticOut),
    );
    _resetController.forward(from: 0.0);
  }

  Future<void> _picuKonfirmasi() async {
    if (!mounted || _sedangMemproses) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _fraction = 1.0;
      _terkonfirmasi = true;
      _sedangMemproses = true;
    });
    try {
      await widget.onConfirmed();
    } finally {
      if (mounted) {
        setState(() {
          _sedangMemproses = false;
          _terkonfirmasi = false;
        });
        _pantulKembali();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = isTemaGelap(context);
    final accent = widget.accentColor ?? merah;
    final gelapAccent = Color.lerp(accent, Colors.black, 0.28)!;
    final sibuk = widget.isLoading || _sedangMemproses;
    const double height = 58;
    const double thumbSize = 48;
    const double pad = 5;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width - 36;
        final travel = math.max(1.0, maxWidth - thumbSize - (pad * 2));
        final thumbLeft = pad + (travel * _fraction.clamp(0.0, 1.0));
        final textOpacity = (1.0 - (_fraction * 1.45)).clamp(0.0, 1.0);

        return ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              height: height,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: dark
                      ? [
                          accent.withValues(alpha: 0.24),
                          const Color(0xFF17090D).withValues(alpha: 0.88),
                        ]
                      : [
                          accent.withValues(alpha: 0.16),
                          Colors.white.withValues(alpha: 0.88),
                        ],
                ),
                border: Border.all(
                  color: accent.withValues(alpha: dark ? 0.48 : 0.42),
                  width: 1.25,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: dark ? 0.26 : 0.16),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  // Jejak progres warna di belakang thumb
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: (thumbLeft + thumbSize + pad).clamp(
                      thumbSize + pad * 2,
                      maxWidth,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(32),
                        gradient: LinearGradient(
                          colors: [
                            accent.withValues(alpha: 0.42),
                            gelapAccent.withValues(alpha: 0.25),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Teks shimmer panduan di tengah kapsul
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 44, right: 16),
                      child: sibuk
                          ? const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 17,
                                  height: 17,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Memproses...',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ],
                            )
                          : Opacity(
                              opacity: textOpacity,
                              child: Shimmer.fromColors(
                                baseColor: dark
                                    ? Colors.white.withValues(alpha: 0.72)
                                    : Color.lerp(accent, Colors.black, 0.30)!,
                                highlightColor: Colors.white,
                                period: const Duration(milliseconds: 1700),
                                child: Text(
                                  widget.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                    letterSpacing: 0.25,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),

                  // Thumb bulat yang digeser dari kiri ke kanan
                  Positioned(
                    left: thumbLeft,
                    top: pad,
                    child: GestureDetector(
                      onHorizontalDragStart: sibuk
                          ? null
                          : (_) {
                              if (_resetController.isAnimating) {
                                _resetController.stop();
                              }
                            },
                      onHorizontalDragUpdate: sibuk
                          ? null
                          : (details) {
                              setState(() {
                                _fraction =
                                    (_fraction + (details.delta.dx / travel))
                                        .clamp(0.0, 1.0);
                              });
                            },
                      onHorizontalDragEnd: sibuk
                          ? null
                          : (_) {
                              if (_fraction >= 0.85) {
                                _picuKonfirmasi();
                              } else {
                                _pantulKembali();
                              }
                            },
                      onHorizontalDragCancel: sibuk ? null : _pantulKembali,
                      child: Container(
                        width: thumbSize,
                        height: thumbSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [accent, gelapAccent],
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.55),
                            width: 1.4,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.48),
                              blurRadius: 12,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: sibuk
                            ? const Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                ),
                              )
                            : Icon(
                                _terkonfirmasi
                                    ? Icons.check_rounded
                                    : Icons.keyboard_double_arrow_right_rounded,
                                color: Colors.white,
                                size: 24,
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
    );
  }
}

String rupiah(double angka) => DataSaungLobster.formatRupiah(angka);

/// Kartu Skeleton Shimmer Liquid Glass adaptif Dark & Light Mode
class GlassSkeletonCard extends StatelessWidget {
  final double? height;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;
  final bool showAvatar;
  final int lines;

  const GlassSkeletonCard({
    super.key,
    this.height,
    this.borderRadius = 22,
    this.margin,
    this.showAvatar = true,
    this.lines = 3,
  });

  @override
  Widget build(BuildContext context) {
    final dark = isTemaGelap(context);
    final baseColor = dark
        ? Colors.white.withValues(alpha: 0.10)
        : merah.withValues(alpha: 0.09);
    final highlightColor = dark
        ? Colors.white.withValues(alpha: 0.28)
        : Colors.white.withValues(alpha: 0.92);
    final barColor = dark ? Colors.white : const Color(0xFFFFD6DA);

    return GlassCard(
      margin: margin,
      borderRadius: borderRadius,
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        height: height,
        child: Shimmer.fromColors(
          baseColor: baseColor,
          highlightColor: highlightColor,
          period: const Duration(milliseconds: 1350),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (showAvatar) ...[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: barColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      height: 14,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    if (lines >= 2) ...[
                      const SizedBox(height: 10),
                      FractionallySizedBox(
                        widthFactor: 0.72,
                        child: Container(
                          height: 11,
                          decoration: BoxDecoration(
                            color: barColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                    if (lines >= 3) ...[
                      const SizedBox(height: 8),
                      FractionallySizedBox(
                        widthFactor: 0.48,
                        child: Container(
                          height: 10,
                          decoration: BoxDecoration(
                            color: barColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Daftar Skeleton Shimmer Liquid Glass adaptif Dark & Light Mode
class GlassSkeletonList extends StatelessWidget {
  final int itemCount;
  final EdgeInsetsGeometry padding;
  final double itemSpacing;
  final double? cardHeight;
  final bool showAvatar;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const GlassSkeletonList({
    super.key,
    this.itemCount = 4,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    this.itemSpacing = 14,
    this.cardHeight,
    this.showAvatar = true,
    this.shrinkWrap = false,
    this.physics,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: padding,
      shrinkWrap: shrinkWrap,
      physics: physics,
      itemCount: itemCount,
      separatorBuilder: (_, _) => SizedBox(height: itemSpacing),
      itemBuilder: (_, index) => GlassSkeletonCard(
        height: cardHeight,
        showAvatar: showAvatar,
        lines: index == 0 ? 3 : 2,
      ),
    );
  }
}

/// Kartu state error kaca buram dengan tombol "Coba Lagi"
class GlassErrorStateCard extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;

  const GlassErrorStateCard({
    super.key,
    this.title = 'Koneksi Terputus',
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassCard(
          padding: const EdgeInsets.all(24),
          borderRadius: 24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: merah.withValues(alpha: 0.16),
                  border: Border.all(color: merah.withValues(alpha: 0.45)),
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: merah,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: warnaTeksUtama(context),
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: warnaTeksSekunder(context),
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: GlassPrimaryButton(
                  label: 'Coba Lagi',
                  icon: Icons.refresh_rounded,
                  onPressed: onRetry,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Widget foto adaptif yang mendukung Data URI Base64 (`data:image/...;base64,...`)
/// maupun URL jaringan (`http`/`https`) secara aman dengan in-memory LRU cache
/// (maks 40 entri) dan downsampling `cacheWidth` agar hemat RAM & mulus saat scroll.
class AdaptivePhotoView extends StatelessWidget {
  static const int _maxCacheEntries = 40;
  static final LinkedHashMap<String, Uint8List> _base64LruCache =
      LinkedHashMap<String, Uint8List>();

  final String? source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? errorWidget;

  /// Set `true` hanya saat tampilan zoom fullscreen agar resolusi penuh dipertahankan.
  final bool fullResolution;

  /// Override opsional untuk `Image.memory` / `Image.network` `cacheWidth`.
  final int? cacheWidth;

  const AdaptivePhotoView({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.errorWidget,
    this.fullResolution = false,
    this.cacheWidth,
  });

  /// Menghapus seluruh cache gambar Base64 di memori (misal saat diperlukan tes/cleanup).
  static void clearCache() => _base64LruCache.clear();

  static String _buildCacheKey(String raw) {
    final len = raw.length;
    final head = raw.substring(0, math.min(48, len));
    final tail = raw.substring(math.max(0, len - 32));
    return '$len:${raw.hashCode}:$head:$tail';
  }

  static Uint8List? _decodeBase64Cached(String raw) {
    final key = _buildCacheKey(raw);
    final cached = _base64LruCache.remove(key);
    if (cached != null) {
      // Refresh posisi ke paling baru (Most Recently Used)
      _base64LruCache[key] = cached;
      return cached;
    }

    try {
      final commaIndex = raw.indexOf(',');
      final payload = commaIndex >= 0 ? raw.substring(commaIndex + 1) : raw;
      final bytes = base64Decode(payload.trim());
      if (bytes.isEmpty) return null;

      if (_base64LruCache.length >= _maxCacheEntries) {
        _base64LruCache.remove(_base64LruCache.keys.first);
      }
      _base64LruCache[key] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  int? _resolveCacheWidth(BuildContext context) {
    if (fullResolution) return null;
    if (cacheWidth != null) return cacheWidth;
    if (width != null && width!.isFinite && width! > 0) {
      final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
      return (width! * dpr).round().clamp(120, 480);
    }
    // Default hemat RAM untuk thumbnail kartu lebar penuh (`double.infinity`)
    return 400;
  }

  Widget _defaultFallback(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: merah.withValues(alpha: 0.12),
      alignment: Alignment.center,
      child: Icon(
        Icons.image_outlined,
        color: warnaTeksSekunder(context),
        size: 24,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = source?.trim() ?? '';
    final fallback = errorWidget ?? _defaultFallback(context);
    final resolvedCacheWidth = _resolveCacheWidth(context);

    Widget content;
    if (trimmed.isEmpty) {
      content = fallback;
    } else if (trimmed.startsWith('data:image')) {
      final bytes = _decodeBase64Cached(trimmed);
      if (bytes == null || bytes.isEmpty) {
        content = fallback;
      } else {
        content = Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          cacheWidth: resolvedCacheWidth,
          gaplessPlayback: true,
          filterQuality:
              fullResolution ? FilterQuality.medium : FilterQuality.low,
          errorBuilder: (_, _, _) => fallback,
        );
      }
    } else if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://')) {
      content = Image.network(
        trimmed,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: resolvedCacheWidth,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            width: width,
            height: height,
            color: merah.withValues(alpha: 0.08),
            alignment: Alignment.center,
            child: const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: merah,
              ),
            ),
          );
        },
      );
    } else {
      content = fallback;
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: content);
    }
    return content;
  }
}

/// Dialog preview gambar layar penuh dengan zoom/pinch (`InteractiveViewer`)
Future<void> showFullscreenPhotoDialog(
  BuildContext context, {
  required String source,
  String title = 'Pratinjau Foto',
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: 0.86),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (dialogContext, _, _) {
      return SafeArea(
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  minScale: 0.9,
                  maxScale: 4.5,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: AdaptivePhotoView(
                        source: source,
                        fit: BoxFit.contain,
                        fullResolution: true,
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 16,
                right: 16,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        color: Colors.black.withValues(alpha: 0.48),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.zoom_in_rounded,
                            color: Colors.white70,
                            size: 19,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 20,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: Colors.black.withValues(alpha: 0.55),
                    ),
                    child: const Text(
                      'Cubit layar untuk memperbesar / perkecil',
                      style: TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
    transitionBuilder: (_, animation, _, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      );
    },
  );
}

/// Dialog umpan balik kaca buram dengan AnimationController, HapticFeedback,
/// efek pulse ring & PathMetrics.extractPath untuk sukses, atau shake animation untuk gagal.
class GlassFeedbackDialog extends StatefulWidget {
  final bool isSuccess;
  final String title;
  final String message;
  final String buttonLabel;
  final Duration? autoCloseAfter;

  const GlassFeedbackDialog({
    super.key,
    required this.isSuccess,
    required this.title,
    required this.message,
    this.buttonLabel = 'Tutup',
    this.autoCloseAfter,
  });

  static Future<void> show(
    BuildContext context, {
    required bool isSuccess,
    required String title,
    required String message,
    String buttonLabel = 'Tutup',
    Duration? autoCloseAfter,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: title,
      barrierColor: Colors.black.withValues(alpha: 0.50),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (dialogContext, _, _) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: GlassFeedbackDialog(
              isSuccess: isSuccess,
              title: title,
              message: message,
              buttonLabel: buttonLabel,
              autoCloseAfter: autoCloseAfter,
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final fade = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        final scale = Tween<double>(begin: 0.86, end: 1.0).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutBack,
            reverseCurve: Curves.easeInBack,
          ),
        );

        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 8 * fade.value,
            sigmaY: 8 * fade.value,
          ),
          child: FadeTransition(
            opacity: fade,
            child: ScaleTransition(scale: scale, child: child),
          ),
        );
      },
    );
  }

  @override
  State<GlassFeedbackDialog> createState() => _GlassFeedbackDialogState();
}

class _GlassFeedbackDialogState extends State<GlassFeedbackDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _circleBounce;
  late final Animation<double> _pulseProgress;
  late final Animation<double> _strokeProgress;
  late final Animation<double> _shakeProgress;
  Timer? _autoCloseTimer;
  bool _sudahTutup = false;

  @override
  void initState() {
    super.initState();

    if (widget.isSuccess) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
    }

    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.isSuccess ? 980 : 760),
    );

    _circleBounce = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.58, curve: Curves.elasticOut),
    );

    _pulseProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.10, 0.92, curve: Curves.easeOutCubic),
    );

    _strokeProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.28, 0.96, curve: Curves.easeOutCubic),
    );

    _shakeProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.18, 0.92, curve: Curves.linear),
    );

    _controller.forward();

    if (widget.autoCloseAfter != null) {
      _autoCloseTimer = Timer(widget.autoCloseAfter!, _tutupDialog);
    }
  }

  void _tutupDialog() {
    if (_sudahTutup || !mounted) return;
    _sudahTutup = true;
    Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    _autoCloseTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = isTemaGelap(context);
    final accent = widget.isSuccess ? hijau : merah;

    return Material(
      type: MaterialType.transparency,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 360),
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? [
                        const Color(0xFF281217).withValues(alpha: 0.92),
                        const Color(0xFF14090C).withValues(alpha: 0.95),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.95),
                        const Color(0xFFFFF2F4).withValues(alpha: 0.94),
                      ],
              ),
              border: Border.all(
                color: accent.withValues(alpha: dark ? 0.48 : 0.36),
                width: 1.35,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: dark ? 0.30 : 0.20),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final shakeT = _shakeProgress.value;
                    final shakeX = widget.isSuccess
                        ? 0.0
                        : math.sin(shakeT * math.pi * 6) *
                            (1.0 - shakeT) *
                            11.0;

                    final bounceScale = widget.isSuccess
                        ? (0.45 + 0.55 * _circleBounce.value).clamp(0.45, 1.2)
                        : (0.78 + 0.22 * _circleBounce.value).clamp(0.78, 1.1);

                    return SizedBox(
                      width: 112,
                      height: 112,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (widget.isSuccess)
                            CustomPaint(
                              size: const Size(112, 112),
                              painter: _ConcentricPulsePainter(
                                progress: _pulseProgress.value,
                                color: accent,
                              ),
                            ),
                          Transform.translate(
                            offset: Offset(shakeX, 0),
                            child: Transform.scale(
                              scale: bounceScale,
                              child: Container(
                                width: 78,
                                height: 78,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      accent.withValues(
                                        alpha: dark ? 0.26 : 0.18,
                                      ),
                                      accent.withValues(
                                        alpha: dark ? 0.10 : 0.07,
                                      ),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: accent.withValues(alpha: 0.28),
                                      blurRadius: 20,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: CustomPaint(
                                  painter: _GlassFeedbackIconPainter(
                                    isSuccess: widget.isSuccess,
                                    ringProgress: _controller.value,
                                    strokeProgress: _strokeProgress.value,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: warnaTeksUtama(context),
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: warnaTeksSekunder(context),
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: GlassPrimaryButton(
                    label: widget.buttonLabel,
                    warna: accent,
                    onPressed: _tutupDialog,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConcentricPulsePainter extends CustomPainter {
  final double progress;
  final Color color;

  const _ConcentricPulsePainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width / 2;

    // Cincin gelombang pertama
    final r1 = lerpDouble(maxR * 0.62, maxR, progress)!;
    final a1 = ((1.0 - progress) * 0.42).clamp(0.0, 1.0);
    canvas.drawCircle(
      center,
      r1,
      Paint()
        ..color = color.withValues(alpha: a1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6 * (1.0 - progress * 0.5),
    );

    // Cincin gelombang kedua sedikit tertunda
    final p2 = ((progress - 0.18) / 0.82).clamp(0.0, 1.0);
    if (p2 > 0.0 && p2 < 1.0) {
      final r2 = lerpDouble(maxR * 0.58, maxR * 0.94, p2)!;
      final a2 = ((1.0 - p2) * 0.30).clamp(0.0, 1.0);
      canvas.drawCircle(
        center,
        r2,
        Paint()
          ..color = color.withValues(alpha: a2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * (1.0 - p2 * 0.5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ConcentricPulsePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

class _GlassFeedbackIconPainter extends CustomPainter {
  final bool isSuccess;
  final double ringProgress;
  final double strokeProgress;
  final Color color;

  const _GlassFeedbackIconPainter({
    required this.isSuccess,
    required this.ringProgress,
    required this.strokeProgress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.43;

    final circlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    final sweepT = (ringProgress / 0.45).clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * sweepT,
      false,
      circlePaint,
    );

    if (strokeProgress <= 0.0) return;

    final symbolPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (isSuccess) {
      final fullCheck = Path()
        ..moveTo(size.width * 0.28, size.height * 0.52)
        ..lineTo(size.width * 0.44, size.height * 0.67)
        ..lineTo(size.width * 0.73, size.height * 0.35);

      for (final metric in fullCheck.computeMetrics()) {
        final extracted = metric.extractPath(
          0.0,
          metric.length * strokeProgress.clamp(0.0, 1.0),
        );
        canvas.drawPath(extracted, symbolPaint);
      }
    } else {
      final line1 = Path()
        ..moveTo(size.width * 0.33, size.height * 0.33)
        ..lineTo(size.width * 0.67, size.height * 0.67);
      final line2 = Path()
        ..moveTo(size.width * 0.67, size.height * 0.33)
        ..lineTo(size.width * 0.33, size.height * 0.67);

      final t1 = (strokeProgress / 0.5).clamp(0.0, 1.0);
      for (final metric in line1.computeMetrics()) {
        canvas.drawPath(
          metric.extractPath(0.0, metric.length * t1),
          symbolPaint,
        );
      }

      if (strokeProgress > 0.5) {
        final t2 = ((strokeProgress - 0.5) / 0.5).clamp(0.0, 1.0);
        for (final metric in line2.computeMetrics()) {
          canvas.drawPath(
            metric.extractPath(0.0, metric.length * t2),
            symbolPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GlassFeedbackIconPainter oldDelegate) {
    return oldDelegate.ringProgress != ringProgress ||
        oldDelegate.strokeProgress != strokeProgress ||
        oldDelegate.isSuccess != isSuccess ||
        oldDelegate.color != color;
  }
}
