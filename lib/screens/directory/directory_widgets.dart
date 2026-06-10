import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/mock/directory_data.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

// ═══════════════════════════════════════════════════════════════
// Shared widgets for the public store directory ("Vitrina").
// Ported from desktop-directory.jsx (DirTopNav, BigStoreCard,
// SmallStoreCard, ListRow, FakeMap) + two helper cards.
// ═══════════════════════════════════════════════════════════════

/// Small open/closed status dot.
class _StatusDot extends StatelessWidget {
  final bool open;
  final double size;

  /// Optional white halo (used over photo gradients).
  final bool halo;

  const _StatusDot({required this.open, this.size = 8, this.halo = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: open ? MoColors.wa : MoColors.inkMuted,
        shape: BoxShape.circle,
        boxShadow: halo
            ? [
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.7),
                  spreadRadius: 3,
                ),
              ]
            : null,
      ),
    );
  }
}

/// Badge pill: 'top' = caramelSoft/caramelDark, 'nuevo' = successBg/successInk.
class DirBadgePill extends StatelessWidget {
  final String badge;
  const DirBadgePill({super.key, required this.badge});

  @override
  Widget build(BuildContext context) {
    final isTop = badge == 'top';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isTop ? MoColors.caramelSoft : MoColors.successBg,
        borderRadius: BorderRadius.circular(MoR.sm),
      ),
      child: Text(
        badge.toUpperCase(),
        style: MoType.ui(9, weight: FontWeight.w700).copyWith(
          color: isTop ? MoColors.caramelDark : MoColors.successInk,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

/// A small "cream chip" badge drawn on a photo gradient (BigStoreCard /
/// SmallStoreCard top-left).
class _CreamBadge extends StatelessWidget {
  final String badge;
  final double fontSize;
  const _CreamBadge({required this.badge, this.fontSize = 10});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: MoColors.cream,
        borderRadius: BorderRadius.circular(MoR.sm),
      ),
      child: Text(
        badge.toUpperCase(),
        style: MoType.ui(
          fontSize,
          weight: FontWeight.w700,
        ).copyWith(color: MoColors.ink, letterSpacing: 0.6),
      ),
    );
  }
}

/// A glassy "Abierta/Cerrada" pill (white translucent) for photo overlays.
class _GlassOpenPill extends StatelessWidget {
  final bool open;
  const _GlassOpenPill({required this.open});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(MoR.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StatusDot(open: open, size: 6),
          const SizedBox(width: 5),
          Text(
            open ? 'Abierta' : 'Cerrada',
            style: MoType.ui(
              11,
              weight: FontWeight.w700,
            ).copyWith(color: open ? MoColors.successInk : MoColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

/// Square gradient thumbnail with the store monogram, mimicking the
/// `inset 0 -6px 12px rgba(0,0,0,0.10)` shadow from the source.
class _GradientThumb extends StatelessWidget {
  final DirectoryStore store;
  final double size;
  final double fontSize;
  const _GradientThumb({
    required this.store,
    required this.size,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MoR.md),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [store.imgFrom, store.imgTo],
        ),
      ),
      child: Stack(
        children: [
          // Inner bottom shadow.
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(MoR.md),
                gradient: LinearGradient(
                  begin: Alignment.center,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.18),
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: Text(
              store.initial,
              style: MoType.display(
                fontSize,
                weight: FontWeight.w700,
              ).copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── DirTopNav ───────────────────────────────────────────────
/// Sticky top nav: caramel "myoning" logo + nav links with active underline,
/// "Tengo cuenta" link and "Crea tu tienda" ink pill button.
class DirTopNav extends StatelessWidget {
  /// Active nav id: 'vitrinear' | 'barrios' | 'cats' | 'mapa'.
  final String active;
  const DirTopNav({super.key, this.active = 'vitrinear'});

  @override
  Widget build(BuildContext context) {
    const links = [
      ['vitrinear', 'Vitrinear'],
      ['barrios', 'Por barrio'],
      ['cats', 'Categorías'],
      ['mapa', 'Mapa'],
    ];
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: MoSp.x7,
        vertical: MoSp.x4,
      ),
      decoration: const BoxDecoration(
        color: MoColors.cream,
        border: Border(bottom: BorderSide(color: MoColors.borderSoft)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.go('/tiendas'),
            child: Text(
              'myoning',
              style: MoType.display(
                18,
                weight: FontWeight.w700,
              ).copyWith(color: MoColors.caramel),
            ),
          ),
          const SizedBox(width: MoSp.x7),
          // Nav links — wrap is safe if width is tight.
          Expanded(
            child: Wrap(
              spacing: MoSp.x5,
              runSpacing: MoSp.x2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final l in links)
                  _NavLink(
                    label: l[1],
                    activeNav: l[0] == active,
                    // 'mapa' → map view; the rest land on the directory.
                    onTap: () => context.go(
                      l[0] == 'mapa' ? '/tiendas/mapa' : '/tiendas',
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: MoSp.x3),
          GestureDetector(
            onTap: () => context.go('/login'),
            child: Text(
              'Tengo cuenta',
              style: MoType.ui(12.5).copyWith(color: MoColors.inkSoft),
            ),
          ),
          const SizedBox(width: MoSp.x3),
          _InkPillButton(
            label: 'Crea tu tienda',
            onTap: () => context.go('/login'),
          ),
        ],
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  final String label;
  final bool activeNav;
  final VoidCallback onTap;
  const _NavLink({
    required this.label,
    required this.activeNav,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: activeNav ? MoColors.caramel : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: MoType.ui(
            13,
            weight: activeNav ? FontWeight.w700 : FontWeight.w500,
          ).copyWith(color: activeNav ? MoColors.ink : MoColors.inkSoft),
        ),
      ),
    );
  }
}

/// Dark "ink" pill button used across the directory.
class _InkPillButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _InkPillButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: MoColors.ink,
          borderRadius: BorderRadius.circular(MoR.pill),
        ),
        child: Text(
          label,
          style: MoType.ui(
            12,
            weight: FontWeight.w700,
          ).copyWith(color: Colors.white),
        ),
      ),
    );
  }
}

// ─── DirBigStoreCard ─────────────────────────────────────────
/// Large editorial card: full-bleed gradient with copy overlaid at the
/// bottom, badge + open pill at top.
class DirBigStoreCard extends StatelessWidget {
  final DirectoryStore store;
  const DirBigStoreCard({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/${store.id}'),
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(minHeight: 360),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MoR.lg),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [store.imgFrom, store.imgTo],
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(MoR.lg),
          child: Stack(
            children: [
              // Inner bottom darkening for legibility.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.45),
                      ],
                      stops: const [0.45, 1.0],
                    ),
                  ),
                ),
              ),
              // Top row: badge + open pill.
              Positioned(
                top: MoSp.x4,
                left: MoSp.x4,
                right: MoSp.x4,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (store.badge != null)
                      _CreamBadge(badge: store.badge!)
                    else
                      const SizedBox.shrink(),
                    _GlassOpenPill(open: store.open),
                  ],
                ),
              ),
              // Bottom copy block.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Padding(
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${store.cat} · ${store.neighborhood}'.toUpperCase(),
                        style: MoType.mono(10).copyWith(
                          color: Colors.white.withValues(alpha: 0.75),
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        store.name,
                        style: MoType.display(
                          34,
                          weight: FontWeight.w500,
                        ).copyWith(color: Colors.white, height: 1.05),
                      ),
                      const SizedBox(height: 8),
                      RichText(
                        text: TextSpan(
                          style: MoType.ui(14).copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                            height: 1.45,
                          ),
                          children: [
                            TextSpan(
                              text: 'Esta semana: ',
                              style: MoType.ui(
                                14,
                                weight: FontWeight.w700,
                              ).copyWith(color: Colors.white),
                            ),
                            TextSpan(text: store.featured),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: RichText(
                              overflow: TextOverflow.ellipsis,
                              text: TextSpan(
                                style: MoType.ui(12).copyWith(
                                  color: Colors.white.withValues(alpha: 0.8),
                                ),
                                children: [
                                  TextSpan(
                                    text: '${store.rating} ★',
                                    style: MoType.ui(
                                      12,
                                      weight: FontWeight.w700,
                                    ).copyWith(color: Colors.white),
                                  ),
                                  TextSpan(
                                    text:
                                        ' · ${store.sales} ventas · ${store.weekItems} disp.',
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: MoSp.x3),
                          _WhitePillButton(
                            label: 'Entrar →',
                            onTap: () => context.push('/${store.id}'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White pill button (used on dark/photo backgrounds).
class _WhitePillButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _WhitePillButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(MoR.pill),
        ),
        child: Text(
          label,
          style: MoType.ui(
            13,
            weight: FontWeight.w700,
          ).copyWith(color: MoColors.ink),
        ),
      ),
    );
  }
}

// ─── DirSmallStoreCard ───────────────────────────────────────
/// White card: gradient image on top (badge + open dot), text block below.
class DirSmallStoreCard extends StatelessWidget {
  final DirectoryStore store;
  const DirSmallStoreCard({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/${store.id}'),
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          color: MoColors.white,
          borderRadius: BorderRadius.circular(MoR.lg),
          border: Border.all(color: MoColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gradient image.
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(MoR.lg),
                ),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 140),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [store.imgFrom, store.imgTo],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.center,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.12),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (store.badge != null)
                        Positioned(
                          top: 10,
                          left: 10,
                          child: _CreamBadge(badge: store.badge!, fontSize: 9),
                        ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: _StatusDot(open: store.open, halo: true),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Text.
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${store.cat} · ${store.neighborhood}'.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MoType.ui(
                      9.5,
                      weight: FontWeight.w700,
                    ).copyWith(color: MoColors.inkMuted, letterSpacing: 1.2),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    store.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MoType.display(17, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  RichText(
                    text: TextSpan(
                      style: MoType.ui(11).copyWith(color: MoColors.inkSoft),
                      children: [
                        TextSpan(
                          text: '${store.rating} ★',
                          style: MoType.ui(
                            11,
                            weight: FontWeight.w700,
                          ).copyWith(color: MoColors.ink),
                        ),
                        TextSpan(text: ' · ${store.sales} ventas'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── DirListRow ──────────────────────────────────────────────
/// Compact row: gradient monogram + name (+badge) + meta + open dot.
class DirListRow extends StatelessWidget {
  final DirectoryStore store;
  final bool mobile;

  /// Optional override badge (the V1 sections force 'nuevo' / 'top').
  final String? badge;
  const DirListRow({
    super.key,
    required this.store,
    this.mobile = false,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final effBadge = badge ?? store.badge;
    return GestureDetector(
      onTap: () => context.push('/${store.id}'),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: mobile ? 12 : 14,
          vertical: mobile ? 10 : 12,
        ),
        decoration: BoxDecoration(
          color: MoColors.white,
          borderRadius: BorderRadius.circular(MoR.md),
          border: Border.all(color: MoColors.border),
        ),
        child: Row(
          children: [
            _GradientThumb(
              store: store,
              size: mobile ? 44 : 56,
              fontSize: mobile ? 14 : 17,
            ),
            const SizedBox(width: MoSp.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          store.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MoType.ui(
                            mobile ? 13 : 14,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (effBadge != null) ...[
                        const SizedBox(width: 6),
                        DirBadgePill(badge: effBadge),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      style: MoType.ui(
                        mobile ? 10.5 : 11,
                      ).copyWith(color: MoColors.inkMuted),
                      children: [
                        TextSpan(
                          text: '${store.cat} · ${store.neighborhood} · ',
                        ),
                        TextSpan(
                          text: '${store.rating} ★',
                          style: MoType.ui(
                            mobile ? 10.5 : 11,
                            weight: FontWeight.w700,
                          ).copyWith(color: MoColors.inkSoft),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: MoSp.x2),
            _StatusDot(open: store.open),
          ],
        ),
      ),
    );
  }
}

// ─── DirCategoryCard ─────────────────────────────────────────
/// Category tile: glyph chip + name + count.
class DirCategoryCard extends StatelessWidget {
  final DirCategory category;

  /// Compact variant used in the mobile horizontal scroll.
  final bool compact;

  /// Whether this category is the active filter (caramel highlight).
  final bool active;

  /// Tapping the card (toggles the category filter on the directory).
  final VoidCallback? onTap;
  const DirCategoryCard({
    super.key,
    required this.category,
    this.compact = false,
    this.active = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final glyph = compact ? 28.0 : 36.0;
    final glyphFont = compact ? 13.0 : 16.0;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.all(compact ? 14 : 18),
        decoration: BoxDecoration(
          color: active ? MoColors.caramelSoft : MoColors.white,
          borderRadius: BorderRadius.circular(MoR.md),
          border: Border.all(
            color: active ? MoColors.caramel : MoColors.border,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: glyph,
              height: glyph,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: MoColors.creamSoft,
                borderRadius: BorderRadius.circular(MoR.sm),
              ),
              child: Text(
                category.icon,
                style: MoType.display(
                  glyphFont,
                  weight: FontWeight.w700,
                ).copyWith(color: MoColors.caramelDark),
              ),
            ),
            SizedBox(height: compact ? 8 : 10),
            Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MoType.ui(compact ? 12 : 13.5, weight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(
              '${category.count} tiendas',
              style: MoType.ui(
                compact ? 10.5 : 11,
              ).copyWith(color: MoColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── DirNeighborhoodCard ─────────────────────────────────────
/// Neighborhood tile: name (+HOT) + count on the left, colored swatch right.
class DirNeighborhoodCard extends StatelessWidget {
  final DirNeighborhood neighborhood;
  final bool compact;

  /// Whether this neighborhood is the active filter (caramel highlight).
  final bool active;

  /// Tapping the card (toggles the neighborhood filter on the directory).
  final VoidCallback? onTap;
  const DirNeighborhoodCard({
    super.key,
    required this.neighborhood,
    this.compact = false,
    this.active = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final swatch = compact ? 24.0 : 28.0;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 14 : 16,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: active ? MoColors.caramelSoft : MoColors.white,
          borderRadius: BorderRadius.circular(MoR.md),
          border: Border.all(
            color: active ? MoColors.caramel : MoColors.border,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          neighborhood.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MoType.ui(
                            compact ? 13 : 14,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (neighborhood.hot) ...[
                        const SizedBox(width: 6),
                        Text(
                          'HOT',
                          style: MoType.ui(
                            compact ? 8 : 9,
                            weight: FontWeight.w700,
                          ).copyWith(color: MoColors.caramel, letterSpacing: 1),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${neighborhood.count} tiendas',
                    style: MoType.ui(
                      compact ? 10.5 : 11,
                    ).copyWith(color: MoColors.inkMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: MoSp.x2),
            Container(
              width: swatch,
              height: swatch,
              decoration: BoxDecoration(
                color: neighborhood.color.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(MoR.sm),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── DirFakeMap ──────────────────────────────────────────────
/// Decorative neighborhood map drawn with CustomPaint (ported from the
/// SVG FakeMap): greenish bg, park rects, a blue river, white street grid
/// and small caramel/white circle markers. `dense` adds more streets and
/// omits the V1 scattered markers (V2 supplies its own pill markers).
class DirFakeMap extends StatelessWidget {
  final bool dense;
  const DirFakeMap({super.key, this.dense = false});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: CustomPaint(painter: _FakeMapPainter(dense: dense)),
    );
  }
}

class _FakeMapPainter extends CustomPainter {
  final bool dense;
  _FakeMapPainter({required this.dense});

  // The source SVG viewBox is 600x480, drawn with preserveAspectRatio slice.
  static const double _vbW = 600;
  static const double _vbH = 480;

  @override
  void paint(Canvas canvas, Size size) {
    // Emulate "xMidYMid slice": cover the box, center-cropping the overflow.
    final scaleX = size.width / _vbW;
    final scaleY = size.height / _vbH;
    final scale = scaleX > scaleY ? scaleX : scaleY;
    final dx = (size.width - _vbW * scale) / 2;
    final dy = (size.height - _vbH * scale) / 2;

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(dx, dy);
    canvas.scale(scale);

    // Background.
    final bg = Paint()..color = const Color(0xFFE5EDD8);
    canvas.drawRect(const Rect.fromLTWH(0, 0, _vbW, _vbH), bg);

    // Park areas (rounded rects).
    final park = Paint()..color = const Color(0xFFC8DCAA);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(380, 80, 180, 160),
        const Radius.circular(4),
      ),
      park,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(40, 280, 120, 100),
        const Radius.circular(4),
      ),
      park,
    );

    // River.
    final river = Paint()
      ..color = const Color(0xFFA8C7DA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = dense ? 12 : 14
      ..strokeCap = StrokeCap.round;
    final riverPath = Path()
      ..moveTo(0, 200)
      ..quadraticBezierTo(150, 180, 300, 220)
      ..quadraticBezierTo(450, 260, 600, 240);
    canvas.drawPath(riverPath, river);

    // Streets — horizontal.
    final street = Paint()..color = Colors.white;
    final hCount = dense ? 10 : 8;
    for (var i = 0; i < hCount; i++) {
      street.strokeWidth = i == 3 ? 10 : 6;
      final y = 50.0 + i * 50;
      canvas.drawLine(Offset(0, y), Offset(_vbW, y), street);
    }
    // Streets — vertical.
    final vCount = dense ? 12 : 10;
    for (var i = 0; i < vCount; i++) {
      street.strokeWidth = i == 4 ? 8 : 4;
      final x = 50.0 + i * 52;
      canvas.drawLine(Offset(x, 0), Offset(x, _vbH), street);
    }

    // Scattered markers — V1 only (dense map supplies pill markers in V2).
    if (!dense) {
      final fillCaramel = Paint()..color = const Color(0xFFC08A4F);
      final fillWhite = Paint()..color = Colors.white;
      final ring = Paint()
        ..color = const Color(0xFFC08A4F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      for (var i = 0; i < 18; i++) {
        final x = 60.0 + (i % 6) * 90 + (i % 3) * 15;
        final y = 60.0 + (i ~/ 6) * 110 + (i % 4) * 10;
        canvas.drawCircle(
          Offset(x, y),
          7,
          i % 3 == 0 ? fillCaramel : fillWhite,
        );
        canvas.drawCircle(Offset(x, y), 7, ring);
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FakeMapPainter oldDelegate) =>
      oldDelegate.dense != dense;
}
