import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/mock/directory_data.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import 'directory_widgets.dart';

/// V2 · MAPA PRIMERO — the split map/list discovery view (ported from
/// DesktopDirectoryV2). Left: a scrollable list of store cards; right: a
/// big decorative map with pill markers. Selecting a marker or a card
/// highlights that store and updates the floating preview card.
class DirectoryMapScreen extends StatefulWidget {
  const DirectoryMapScreen({super.key});

  @override
  State<DirectoryMapScreen> createState() => _DirectoryMapScreenState();
}

class _DirectoryMapScreenState extends State<DirectoryMapScreen> {
  // Default selection mirrors the source ('vero').
  String _activeId = 'vero';

  // Active filters for the list pane. `_catFilter == 'Todas'` means no filter.
  String _query = '';
  String _catFilter = 'Todas';

  final TextEditingController _searchController = TextEditingController();

  // Marker positions as fractions of the map box (ported from the source).
  // Every id here is a real storefront.
  static const List<_MarkerSpec> _markers = [
    _MarkerSpec('vero', 0.38, 0.42, 'Vero · tortas'),
    _MarkerSpec('soo', 0.52, 0.38, 'Soo · coreana'),
    _MarkerSpec('trinity', 0.45, 0.52, 'Trinity · plantas'),
    _MarkerSpec('loreto', 0.60, 0.60, 'Loreto · velas'),
    _MarkerSpec('mati', 0.70, 0.32, 'Mati · mermeladas'),
    _MarkerSpec('cami', 0.30, 0.64, 'Cami · galletas'),
    _MarkerSpec('tomas', 0.24, 0.48, 'Tomás · café'),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  DirectoryStore get _activeStore => kDirectoryStores.firstWhere(
    (s) => s.id == _activeId,
    orElse: () => kDirectoryStores[0],
  );

  /// The list pane stores, narrowed by the search box + category pill.
  List<DirectoryStore> get _listStores {
    final q = _query.trim().toLowerCase();
    return kDirectoryStores.where((s) {
      if (q.isNotEmpty) {
        final haystack = [
          s.name,
          s.owner,
          s.cat,
          s.neighborhood,
          ...s.tags,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      switch (_catFilter) {
        case 'Todas':
          return true;
        case 'Abiertas ahora':
          return s.open;
        case 'Pan':
          return s.cat == 'Panadería';
        default:
          return s.cat == _catFilter;
      }
    }).toList();
  }

  void _select(String id) => setState(() => _activeId = id);
  void _setQuery(String v) => setState(() => _query = v);
  void _setCat(String c) => setState(() => _catFilter = c);

  @override
  Widget build(BuildContext context) {
    final listStores = _listStores;
    return Scaffold(
      backgroundColor: MoColors.cream,
      body: Column(
        children: [
          const DirTopNav(active: 'mapa'),
          _FilterStrip(
            searchController: _searchController,
            query: _query,
            activeCat: _catFilter,
            resultCount: listStores.length,
            onQueryChanged: _setQuery,
            onCatSelected: _setCat,
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                // Narrow fallback: stack list over map so it stays usable.
                if (c.maxWidth < 720) {
                  return SingleChildScrollView(
                    child: Column(
                      children: [
                        SizedBox(
                          height: 320,
                          child: _MapPane(
                            activeId: _activeId,
                            markers: _markers,
                            store: _activeStore,
                            onSelect: _select,
                          ),
                        ),
                        _StoreListPane(
                          activeId: _activeId,
                          stores: listStores,
                          shrinkWrap: true,
                        ),
                      ],
                    ),
                  );
                }
                return Row(
                  children: [
                    SizedBox(
                      width: 420,
                      child: _StoreListPane(
                        activeId: _activeId,
                        stores: listStores,
                      ),
                    ),
                    Expanded(
                      child: _MapPane(
                        activeId: _activeId,
                        markers: _markers,
                        store: _activeStore,
                        onSelect: _select,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MarkerSpec {
  final String id;
  final double x;
  final double y;
  final String label;
  const _MarkerSpec(this.id, this.x, this.y, this.label);
}

// ─── Filter strip ────────────────────────────────────────────
class _FilterStrip extends StatelessWidget {
  final TextEditingController searchController;
  final String query;
  final String activeCat;
  final int resultCount;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String> onCatSelected;
  const _FilterStrip({
    required this.searchController,
    required this.query,
    required this.activeCat,
    required this.resultCount,
    required this.onQueryChanged,
    required this.onCatSelected,
  });

  @override
  Widget build(BuildContext context) {
    const cats = [
      'Todas',
      'Abiertas ahora',
      'Tortas',
      'Comida casera',
      'Pan',
      'Sushi',
      'Artesanía',
      'Plantas',
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: MoSp.x6, vertical: 12),
      decoration: const BoxDecoration(
        color: MoColors.cream,
        border: Border(bottom: BorderSide(color: MoColors.borderSoft)),
      ),
      child: Row(
        children: [
          // Search box — caps at 360 but shrinks on narrow widths.
          Flexible(
            flex: 3,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: MoColors.white,
                  borderRadius: BorderRadius.circular(MoR.pill),
                  border: Border.all(color: MoColors.border),
                ),
                child: TextField(
                  controller: searchController,
                  onChanged: onQueryChanged,
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: 'Buscar tienda, producto, vecina...',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(width: 1, height: 24, color: MoColors.border),
          const SizedBox(width: 12),
          // Category pills — scroll horizontally so they never overflow.
          Flexible(
            flex: 5,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < cats.length; i++) ...[
                    _StripPill(
                      label: cats[i],
                      active: cats[i] == activeCat,
                      onTap: () => onCatSelected(cats[i]),
                    ),
                    if (i != cats.length - 1) const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '$resultCount tiendas · ordenar:',
            style: MoType.ui(11.5).copyWith(color: MoColors.inkMuted),
          ),
          const SizedBox(width: 8),
          _SortDropdown(),
        ],
      ),
    );
  }
}

/// Dark-when-active strip pill.
class _StripPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _StripPill({
    required this.label,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? MoColors.ink : Colors.transparent,
          borderRadius: BorderRadius.circular(MoR.pill),
          border: Border.all(color: active ? MoColors.ink : MoColors.border),
        ),
        child: Text(
          label,
          style: MoType.ui(
            11.5,
            weight: active ? FontWeight.w600 : FontWeight.w500,
          ).copyWith(color: active ? MoColors.cream : MoColors.inkSoft),
        ),
      ),
    );
  }
}

/// Decorative sort dropdown (non-functional).
class _SortDropdown extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: MoColors.white,
        borderRadius: BorderRadius.circular(MoR.sm),
        border: Border.all(color: MoColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Más cercanas',
            style: MoType.ui(11.5).copyWith(color: MoColors.ink),
          ),
          const SizedBox(width: 4),
          Icon(Icons.keyboard_arrow_down, size: 14, color: MoColors.inkMuted),
        ],
      ),
    );
  }
}

// ─── Left list pane ──────────────────────────────────────────
class _StoreListPane extends StatelessWidget {
  final String activeId;
  final List<DirectoryStore> stores;
  final bool shrinkWrap;
  const _StoreListPane({
    required this.activeId,
    required this.stores,
    this.shrinkWrap = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: MoColors.border)),
      ),
      child: ListView(
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          Text(
            'Mostrando ${stores.length} de ${kDirectoryStores.length} · Tiendas reales'
                .toUpperCase(),
            style: MoType.ui(
              10.5,
              weight: FontWeight.w700,
            ).copyWith(color: MoColors.inkMuted, letterSpacing: 1.4),
          ),
          const SizedBox(height: 10),
          if (stores.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Text(
                'No encontramos tiendas con esos filtros.',
                textAlign: TextAlign.center,
                style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
              ),
            )
          else
            for (final s in stores) ...[
              _MapStoreCard(
                store: s,
                selected: s.id == activeId,
                onTap: () => context.push('/${s.id}'),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

/// List card with a caramel border when selected.
class _MapStoreCard extends StatelessWidget {
  final DirectoryStore store;
  final bool selected;
  final VoidCallback onTap;
  const _MapStoreCard({
    required this.store,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: MoColors.white,
          borderRadius: BorderRadius.circular(MoR.md),
          border: Border.all(
            color: selected ? MoColors.caramel : MoColors.border,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            _Thumb(store: store, size: 60, fontSize: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          store.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MoType.ui(14, weight: FontWeight.w600),
                        ),
                      ),
                      if (store.badge != null) ...[
                        const SizedBox(width: 6),
                        DirBadgePill(badge: store.badge!),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${store.cat} · ${store.neighborhood} · ${store.building}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MoType.ui(11).copyWith(color: MoColors.inkMuted),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      RichText(
                        text: TextSpan(
                          style: MoType.ui(
                            11,
                          ).copyWith(color: MoColors.inkSoft),
                          children: [
                            TextSpan(
                              text: '${store.rating} ★',
                              style: MoType.ui(
                                11,
                                weight: FontWeight.w700,
                              ).copyWith(color: MoColors.ink),
                            ),
                            TextSpan(text: '  ·  ${store.sales} ventas  ·  '),
                          ],
                        ),
                      ),
                      _OpenLabel(open: store.open),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text('→', style: MoType.ui(14).copyWith(color: MoColors.inkMuted)),
          ],
        ),
      ),
    );
  }
}

/// "Abierta/Cerrada" inline label with a dot.
class _OpenLabel extends StatelessWidget {
  final bool open;
  const _OpenLabel({required this.open});

  @override
  Widget build(BuildContext context) {
    final color = open ? MoColors.wa : MoColors.inkMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          open ? 'Abierta' : 'Cerrada',
          style: MoType.ui(11, weight: FontWeight.w600).copyWith(color: color),
        ),
      ],
    );
  }
}

/// Gradient monogram thumbnail (local copy — keeps the widget self-contained).
class _Thumb extends StatelessWidget {
  final DirectoryStore store;
  final double size;
  final double fontSize;
  const _Thumb({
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
          Positioned.fill(
            child: DecoratedBox(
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

// ─── Right map pane ──────────────────────────────────────────
class _MapPane extends StatelessWidget {
  final String activeId;
  final List<_MarkerSpec> markers;
  final DirectoryStore store;
  final ValueChanged<String> onSelect;
  const _MapPane({
    required this.activeId,
    required this.markers,
    required this.store,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFE5EDD8),
      child: LayoutBuilder(
        builder: (context, c) {
          return Stack(
            children: [
              const DirFakeMap(dense: true),
              // Markers positioned proportionally.
              for (final m in markers)
                Positioned(
                  left: m.x * c.maxWidth,
                  top: m.y * c.maxHeight,
                  child: FractionalTranslation(
                    translation: const Offset(-0.5, -1.0),
                    child: _MapMarker(
                      label: m.label,
                      active: m.id == activeId,
                      onTap: () => onSelect(m.id),
                    ),
                  ),
                ),
              // Active-store preview card (bottom-left).
              Positioned(
                left: 24,
                bottom: 24,
                child: _ActivePreviewCard(store: store),
              ),
              // Map controls (top-right).
              const Positioned(top: 16, right: 16, child: _MapControls()),
            ],
          );
        },
      ),
    );
  }
}

/// Pill marker with a little stem; ink when active.
class _MapMarker extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _MapMarker({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = active ? MoColors.ink : MoColors.white;
    final fg = active ? Colors.white : MoColors.ink;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(MoR.pill),
              border: Border.all(color: bg, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              label,
              style: MoType.ui(
                11.5,
                weight: FontWeight.w700,
              ).copyWith(color: fg),
            ),
          ),
          Container(
            width: 2,
            height: 12,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ],
      ),
    );
  }
}

/// Floating preview card for the active store.
class _ActivePreviewCard extends StatelessWidget {
  final DirectoryStore store;
  const _ActivePreviewCard({required this.store});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 320,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MoColors.white,
        borderRadius: BorderRadius.circular(MoR.lg),
        border: Border.all(color: MoColors.border),
        boxShadow: [
          BoxShadow(
            color: MoColors.ink.withValues(alpha: 0.18),
            blurRadius: 40,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _Thumb(store: store, size: 48, fontSize: 16),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      store.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MoType.ui(14, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${store.cat} · ${store.neighborhood}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MoType.ui(11).copyWith(color: MoColors.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          RichText(
            text: TextSpan(
              style: MoType.ui(12).copyWith(color: MoColors.inkSoft),
              children: [
                TextSpan(
                  text: 'Esta semana: ',
                  style: MoType.display(
                    13,
                    weight: FontWeight.w700,
                  ).copyWith(color: MoColors.ink),
                ),
                TextSpan(text: store.featured),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              RichText(
                text: TextSpan(
                  style: MoType.ui(11.5).copyWith(color: MoColors.inkSoft),
                  children: [
                    TextSpan(
                      text: '${store.rating} ★',
                      style: MoType.ui(
                        11.5,
                        weight: FontWeight.w700,
                      ).copyWith(color: MoColors.ink),
                    ),
                    TextSpan(text: ' · ${store.sales} ventas'),
                  ],
                ),
              ),
              _OpenLabel(open: store.open),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => context.push('/${store.id}'),
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: MoColors.ink,
                borderRadius: BorderRadius.circular(MoR.md),
              ),
              child: Text(
                'Ver tienda →',
                style: MoType.ui(
                  13,
                  weight: FontWeight.w700,
                ).copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Map zoom / recenter controls (decorative).
class _MapControls extends StatelessWidget {
  const _MapControls();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: const [
        _MapBtn(glyph: '+'),
        SizedBox(height: 6),
        _MapBtn(glyph: '−'),
        SizedBox(height: 6),
        _MapBtn(glyph: '⌖', fontSize: 14),
      ],
    );
  }
}

class _MapBtn extends StatelessWidget {
  final String glyph;
  final double fontSize;
  const _MapBtn({required this.glyph, this.fontSize = 18});

  @override
  Widget build(BuildContext context) {
    // Decorative chrome over the fake map — no real zoom to drive, so this is
    // intentionally non-interactive (not a dead button).
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: MoColors.white,
        borderRadius: BorderRadius.circular(MoR.sm),
        border: Border.all(color: MoColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        glyph,
        style: MoType.ui(
          fontSize,
          weight: FontWeight.w500,
        ).copyWith(color: MoColors.ink),
      ),
    );
  }
}
