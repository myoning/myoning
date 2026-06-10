import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/mock/directory_data.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import 'directory_widgets.dart';

/// The three data-backed quick filters. Each maps to a predicate on a store.
enum DirQuickFilter { abiertas, sinGluten, vegana }

extension on DirQuickFilter {
  String get label => switch (this) {
    DirQuickFilter.abiertas => 'Abiertas ahora',
    DirQuickFilter.sinGluten => 'Sin gluten',
    DirQuickFilter.vegana => 'Vegana',
  };

  bool matches(DirectoryStore s) => switch (this) {
    DirQuickFilter.abiertas => s.open,
    DirQuickFilter.sinGluten => s.tags.contains('sin gluten'),
    DirQuickFilter.vegana => s.tags.contains('vegano'),
  };
}

/// Maps a [DirCategory.id] to the `store.cat` label it represents. Ids with no
/// real store (e.g. `belleza`) simply match nothing.
const Map<String, String> _kCategoryToCat = {
  'tortas': 'Tortas',
  'pan': 'Panadería',
  'casera': 'Comida casera',
  'galletas': 'Galletas',
  'cafe': 'Café & bebidas',
  'conserva': 'Conservas',
  'plantas': 'Plantas',
  'belleza': 'Belleza',
  'artesania': 'Artesanía',
  'sushi': 'Sushi',
};

/// Bundle of the active filter values + their setters, threaded down to the
/// desktop and mobile bodies so every interactive element drives one state.
class _DirController {
  final String query;
  final String? categoryId;
  final String? neighborhoodId;
  final DirQuickFilter? quickFilter;

  /// Shared controller for the search text field(s).
  final TextEditingController searchController;

  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String> onToggleCategory;
  final ValueChanged<String> onToggleNeighborhood;
  final ValueChanged<DirQuickFilter> onToggleQuick;
  final VoidCallback onClear;

  const _DirController({
    required this.query,
    required this.categoryId,
    required this.neighborhoodId,
    required this.quickFilter,
    required this.searchController,
    required this.onQueryChanged,
    required this.onToggleCategory,
    required this.onToggleNeighborhood,
    required this.onToggleQuick,
    required this.onClear,
  });

  /// True when any filter narrows the listing — switches the page to results.
  bool get hasFilter =>
      query.trim().isNotEmpty ||
      categoryId != null ||
      neighborhoodId != null ||
      quickFilter != null;

  /// The 10 real stores narrowed by the active filters.
  List<DirectoryStore> get filtered {
    final q = query.trim().toLowerCase();
    final cat = categoryId == null ? null : _kCategoryToCat[categoryId];
    final hood = neighborhoodId == null
        ? null
        : kDirNeighborhoods.firstWhere((n) => n.id == neighborhoodId).name;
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
      if (cat != null && s.cat != cat) return false;
      if (hood != null && s.neighborhood != hood) return false;
      if (quickFilter != null && !quickFilter!.matches(s)) return false;
      return true;
    }).toList();
  }
}

/// Public store directory ("Vitrina de tiendas") — buyer-facing discovery
/// surface at route `/tiendas`. Responsive: >=1000px renders the V1
/// hyperlocal desktop layout, otherwise the mobile feed.
///
/// This is NOT a marketplace: no cart, no checkout, no ranking. The voice
/// is "tu vecina con su tiendita" and the verb is "vitrinear".
class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({super.key});

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  String _query = '';
  String? _categoryId;
  String? _neighborhoodId;
  DirQuickFilter? _quickFilter;

  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _setQuery(String v) => setState(() => _query = v);

  void _toggleCategory(String id) =>
      setState(() => _categoryId = _categoryId == id ? null : id);

  void _toggleNeighborhood(String id) =>
      setState(() => _neighborhoodId = _neighborhoodId == id ? null : id);

  void _toggleQuick(DirQuickFilter f) =>
      setState(() => _quickFilter = _quickFilter == f ? null : f);

  void _clear() {
    setState(() {
      _query = '';
      _categoryId = null;
      _neighborhoodId = null;
      _quickFilter = null;
    });
    _searchController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _DirController(
      query: _query,
      categoryId: _categoryId,
      neighborhoodId: _neighborhoodId,
      quickFilter: _quickFilter,
      searchController: _searchController,
      onQueryChanged: _setQuery,
      onToggleCategory: _toggleCategory,
      onToggleNeighborhood: _toggleNeighborhood,
      onToggleQuick: _toggleQuick,
      onClear: _clear,
    );
    return Scaffold(
      backgroundColor: MoColors.cream,
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 1000) {
            return _DesktopDirectoryV1(c: controller);
          }
          return _MobileDirectory(c: controller);
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// V1 · VITRINA HYPERLOCAL (desktop, width >= 1000)
// ═══════════════════════════════════════════════════════════════
class _DesktopDirectoryV1 extends StatelessWidget {
  final _DirController c;
  const _DesktopDirectoryV1({required this.c});

  @override
  Widget build(BuildContext context) {
    final thisWeek = kDirectoryStores.where((s) => s.open).take(4).toList();
    final newOnes = kDirectoryStores.where((s) => s.badge == 'nuevo').toList();
    final top = kDirectoryStores.where((s) => s.badge == 'top').toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DirTopNav(active: 'vitrinear'),
          _DesktopHero(c: c),
          if (c.hasFilter)
            _DesktopResults(c: c)
          else ...[
            _DesktopThisWeek(thisWeek: thisWeek, c: c),
            _DesktopByNeighborhood(c: c),
            _DesktopByCategory(c: c),
            _DesktopNewAndTop(newOnes: newOnes, top: top),
          ],
          const _DesktopFooterCta(),
          const _DesktopFooterLine(),
        ],
      ),
    );
  }
}

/// Results view (desktop) shown whenever a filter is active: a header with the
/// match count + "Limpiar filtros", then the matching stores in a grid (or a
/// friendly empty state).
class _DesktopResults extends StatelessWidget {
  final _DirController c;
  const _DesktopResults({required this.c});

  @override
  Widget build(BuildContext context) {
    final results = c.filtered;
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x7, MoSp.x8, MoSp.x7, MoSp.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DesktopSectionHead(
            eyebrow: 'Resultados',
            titleStart: '${results.length} ',
            titleItalic: results.length == 1 ? 'tienda' : 'tiendas',
            trailing: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: c.onClear,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(MoR.pill),
                  border: Border.all(color: MoColors.border),
                ),
                child: Text(
                  'Limpiar filtros',
                  style: MoType.ui(
                    12.5,
                    weight: FontWeight.w600,
                  ).copyWith(color: MoColors.inkSoft),
                ),
              ),
            ),
          ),
          if (results.isEmpty)
            const _DirEmptyState()
          else
            LayoutBuilder(
              builder: (context, cc) {
                final cols = cc.maxWidth >= 1200 ? 4 : 3;
                return GridView.count(
                  crossAxisCount: cols,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 0.82,
                  children: [
                    for (final s in results) DirSmallStoreCard(store: s),
                  ],
                );
              },
            ),
          const SizedBox(height: MoSp.x6),
        ],
      ),
    );
  }
}

/// Friendly empty state shown when no store matches the active filters.
class _DirEmptyState extends StatelessWidget {
  const _DirEmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'No encontramos tiendas con esos filtros.',
            textAlign: TextAlign.center,
            style: MoType.display(
              20,
              weight: FontWeight.w600,
            ).copyWith(color: MoColors.ink),
          ),
          const SizedBox(height: 8),
          Text(
            'Prueba con menos filtros o busca otra cosa.',
            textAlign: TextAlign.center,
            style: MoType.ui(13.5).copyWith(color: MoColors.inkSoft),
          ),
        ],
      ),
    );
  }
}

/// Section header: mono eyebrow + Fraunces title (with italic span) and an
/// optional trailing action, sitting above an ink underline.
class _DesktopSectionHead extends StatelessWidget {
  final String eyebrow;
  final String titleStart;
  final String? titleItalic;
  final String? titleEnd;
  final Widget? trailing;
  const _DesktopSectionHead({
    required this.eyebrow,
    required this.titleStart,
    this.titleItalic,
    this.titleEnd,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: MoSp.x6),
      padding: const EdgeInsets.only(bottom: MoSp.x4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: MoColors.ink)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow.toUpperCase(),
                  style: MoType.mono(
                    11,
                  ).copyWith(color: MoColors.caramel, letterSpacing: 1.8),
                ),
                const SizedBox(height: 6),
                RichText(
                  text: TextSpan(
                    style: MoType.display(
                      36,
                      weight: FontWeight.w600,
                    ).copyWith(color: MoColors.ink, letterSpacing: -0.7),
                    children: [
                      TextSpan(text: titleStart),
                      if (titleItalic != null)
                        TextSpan(
                          text: titleItalic,
                          style: MoType.display(36, weight: FontWeight.w400)
                              .copyWith(
                                color: MoColors.ink,
                                fontStyle: FontStyle.italic,
                                letterSpacing: -0.7,
                              ),
                        ),
                      if (titleEnd != null) TextSpan(text: titleEnd),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: MoSp.x4), trailing!],
        ],
      ),
    );
  }
}

class _DesktopHero extends StatelessWidget {
  final _DirController c;
  const _DesktopHero({required this.c});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(MoSp.x7, MoSp.x9, MoSp.x7, 36),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: MoColors.border)),
      ),
      child: LayoutBuilder(
        builder: (context, cc) {
          // Place the rotated "¿Eres tú quien vende?" card to the right when
          // there's room; stack it under the hero on tighter widths.
          final wide = cc.maxWidth >= 1200;
          final hero = _heroBody(context);
          final promo = const _HeroPromoCard();
          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 920),
                    child: hero,
                  ),
                ),
                const SizedBox(width: MoSp.x6),
                promo,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: hero,
              ),
              const SizedBox(height: MoSp.x6),
              promo,
            ],
          );
        },
      ),
    );
  }

  Widget _heroBody(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Vitrinear · 174 tiendas activas esta semana'.toUpperCase(),
          style: MoType.mono(
            11,
          ).copyWith(color: MoColors.caramel, letterSpacing: 1.8),
        ),
        const SizedBox(height: 14),
        RichText(
          text: TextSpan(
            style: MoType.display(
              72,
              weight: FontWeight.w500,
            ).copyWith(color: MoColors.ink, letterSpacing: -2, height: 0.96),
            children: [
              const TextSpan(text: '¿Qué '),
              TextSpan(
                text: 'está horneando',
                style: MoType.display(72, weight: FontWeight.w500).copyWith(
                  color: MoColors.ink,
                  fontStyle: FontStyle.italic,
                  letterSpacing: -2,
                  height: 0.96,
                ),
              ),
              const TextSpan(text: ' tu barrio?'),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Text(
            'Vecinas y vecinos vendiendo lo que saben hacer. Tortas, pan, sushi, plantas, velas, lo que necesites — todo a coordinación directa por WhatsApp.',
            style: MoType.ui(
              17,
            ).copyWith(color: MoColors.inkSoft, height: 1.55),
          ),
        ),
        const SizedBox(height: 28),
        _HeroSearchBar(c: c),
        const SizedBox(height: 16),
        _HeroQuickFilters(c: c),
      ],
    );
  }
}

/// Pill search bar: editable text field + location chip + ink "Buscar" button.
/// Typing filters live; the button refocuses the field for an explicit submit.
class _HeroSearchBar extends StatelessWidget {
  final _DirController c;
  const _HeroSearchBar({required this.c});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: MoColors.white,
          borderRadius: BorderRadius.circular(MoR.pill),
          border: Border.all(color: MoColors.ink),
          boxShadow: [
            BoxShadow(
              color: MoColors.ink.withValues(alpha: 0.06),
              blurRadius: 24,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: TextField(
                  controller: c.searchController,
                  onChanged: c.onQueryChanged,
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText:
                        '¿Qué se te antoja? Ej: tortas, pan masa madre, sushi...',
                  ),
                ),
              ),
            ),
            Container(width: 1, height: 24, color: MoColors.border),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: MoColors.caramel,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'En Providencia',
                    style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '▾',
                    style: MoType.ui(11).copyWith(color: MoColors.inkMuted),
                  ),
                ],
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => c.onQueryChanged(c.searchController.text),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 26),
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: MoColors.ink,
                  borderRadius: BorderRadius.circular(MoR.pill),
                ),
                child: Text(
                  'Buscar',
                  style: MoType.ui(
                    14,
                    weight: FontWeight.w700,
                  ).copyWith(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroQuickFilters extends StatelessWidget {
  final _DirController c;
  const _HeroQuickFilters({required this.c});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final f in DirQuickFilter.values)
          _FilterPill(
            label: f.label,
            active: c.quickFilter == f,
            onTap: () => c.onToggleQuick(f),
          ),
      ],
    );
  }
}

/// Quick-filter / category pill (caramel-soft when active).
class _FilterPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  /// When true, the inactive background is white (mobile) instead of clear.
  final bool whiteWhenIdle;
  const _FilterPill({
    required this.label,
    required this.onTap,
    this.active = false,
    this.whiteWhenIdle = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = active
        ? MoColors.caramelSoft
        : (whiteWhenIdle ? MoColors.white : Colors.transparent);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(MoR.pill),
          border: Border.all(
            color: active ? MoColors.caramel : MoColors.border,
          ),
        ),
        child: Text(
          label,
          style: MoType.ui(
            12,
            weight: active ? FontWeight.w600 : FontWeight.w500,
          ).copyWith(color: active ? MoColors.caramelDark : MoColors.inkSoft),
        ),
      ),
    );
  }
}

/// Rotated dark card in the hero ("¿Eres tú quien vende?").
class _HeroPromoCard extends StatelessWidget {
  const _HeroPromoCard();

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: 2 * 3.1415926535 / 180,
      child: Container(
        width: 280,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: MoColors.ink,
          borderRadius: BorderRadius.circular(MoR.lg),
          boxShadow: [
            BoxShadow(
              color: MoColors.ink.withValues(alpha: 0.18),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '¿Eres tú quien vende?'.toUpperCase(),
              style: MoType.mono(
                10,
              ).copyWith(color: MoColors.caramel, letterSpacing: 1.5),
            ),
            const SizedBox(height: 8),
            Text(
              'Pon tu tiendita en este listado.',
              style: MoType.display(
                22,
                weight: FontWeight.w600,
              ).copyWith(color: Colors.white, height: 1.15),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => context.go('/login'),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: MoColors.cream,
                  borderRadius: BorderRadius.circular(MoR.pill),
                ),
                child: Text(
                  'Crear mi tienda →',
                  style: MoType.ui(
                    12.5,
                    weight: FontWeight.w700,
                  ).copyWith(color: MoColors.ink),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "I · Esta semana" — 1 big card spanning two rows + small cards.
/// The source uses a 3-col / 2-row CSS grid with the big card occupying
/// the left column for both rows. Approximated with a Row: big card on the
/// left, a 2x2 grid of small cards on the right.
class _DesktopThisWeek extends StatelessWidget {
  final List<DirectoryStore> thisWeek;
  final _DirController c;
  const _DesktopThisWeek({required this.thisWeek, required this.c});

  @override
  Widget build(BuildContext context) {
    // Source: BigStoreCard(thisWeek[0]) + Small(thisWeek[1..3]) + Small(dir[5]).
    final big = thisWeek.isNotEmpty ? thisWeek[0] : kDirectoryStores[0];
    final smalls = <DirectoryStore>[
      if (thisWeek.length > 1) thisWeek[1],
      if (thisWeek.length > 2) thisWeek[2],
      if (thisWeek.length > 3) thisWeek[3],
      kDirectoryStores[5],
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x7, MoSp.x8, MoSp.x7, MoSp.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DesktopSectionHead(
            eyebrow: 'I · Esta semana en MyOning',
            titleStart: 'Lo más pedido ',
            titleItalic: 'en tu zona',
            trailing: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => c.onToggleQuick(DirQuickFilter.abiertas),
              child: Text(
                'Ver todas las activas →',
                style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
              ),
            ),
          ),
          SizedBox(
            height: 480,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 3, child: DirBigStoreCard(store: big)),
                const SizedBox(width: 16),
                Expanded(
                  flex: 4,
                  child: GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (final s in smalls) DirSmallStoreCard(store: s),
                    ],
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

/// "II · Tu barrio primero" — FakeMap (left) + neighborhood grid (right).
class _DesktopByNeighborhood extends StatelessWidget {
  final _DirController c;
  const _DesktopByNeighborhood({required this.c});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x7, MoSp.x8, MoSp.x7, MoSp.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DesktopSectionHead(
            eyebrow: 'II · Tu barrio primero',
            titleStart: 'Tiendas ',
            titleItalic: 'cerca tuyo',
            trailing: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => context.go('/tiendas/mapa'),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(MoR.pill),
                  border: Border.all(color: MoColors.border),
                ),
                child: Text(
                  '📍 Ver en el mapa',
                  style: MoType.ui(12).copyWith(color: MoColors.inkSoft),
                ),
              ),
            ),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Map.
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 420),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(MoR.lg),
                      child: Stack(
                        children: [
                          const DirFakeMap(),
                          Positioned(
                            top: 16,
                            left: 16,
                            right: 16,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _MapChip(
                                  child: RichText(
                                    text: TextSpan(
                                      style: MoType.ui(
                                        11.5,
                                        weight: FontWeight.w600,
                                      ).copyWith(color: MoColors.ink),
                                      children: const [
                                        TextSpan(
                                          text: '● ',
                                          style: TextStyle(
                                            color: MoColors.caramel,
                                          ),
                                        ),
                                        TextSpan(text: '38 tiendas a 1 km'),
                                      ],
                                    ),
                                  ),
                                ),
                                _MapChip(
                                  onTap: () => context.go('/tiendas/mapa'),
                                  child: Text(
                                    'Abrir mapa completo →',
                                    style: MoType.ui(
                                      11.5,
                                      weight: FontWeight.w600,
                                    ).copyWith(color: MoColors.ink),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                // Neighborhood rail.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Otros barrios'.toUpperCase(),
                        style: MoType.ui(10, weight: FontWeight.w700).copyWith(
                          color: MoColors.inkMuted,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: 3.2,
                        children: [
                          for (final n in kDirNeighborhoods)
                            DirNeighborhoodCard(
                              neighborhood: n,
                              active: c.neighborhoodId == n.id,
                              onTap: () => c.onToggleNeighborhood(n.id),
                            ),
                        ],
                      ),
                    ],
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

/// White rounded chip floated over the map.
class _MapChip extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  const _MapChip({required this.child, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: MoColors.white,
          borderRadius: BorderRadius.circular(MoR.md),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

/// "III · Por categoría" — grid of category cards, 5 per row.
class _DesktopByCategory extends StatelessWidget {
  final _DirController c;
  const _DesktopByCategory({required this.c});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x7, MoSp.x8, MoSp.x7, MoSp.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _DesktopSectionHead(
            eyebrow: 'III · Por categoría',
            titleStart: '¿Qué ',
            titleItalic: 'te late',
            titleEnd: '?',
          ),
          GridView.count(
            crossAxisCount: 5,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.5,
            children: [
              for (final cat in kDirCategories)
                DirCategoryCard(
                  category: cat,
                  active: c.categoryId == cat.id,
                  onTap: () => c.onToggleCategory(cat.id),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "IV/V · Nuevas + Top del barrio" — two columns of list rows.
class _DesktopNewAndTop extends StatelessWidget {
  final List<DirectoryStore> newOnes;
  final List<DirectoryStore> top;
  const _DesktopNewAndTop({required this.newOnes, required this.top});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(MoSp.x7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _listColumn(
              eyebrow: 'IV · Recién llegan',
              title: 'Nuevas en MyOning',
              stores: newOnes,
              badge: 'nuevo',
            ),
          ),
          const SizedBox(width: MoSp.x7),
          Expanded(
            child: _listColumn(
              eyebrow: 'V · Recomendadas',
              title: 'Top del barrio',
              stores: top,
              badge: 'top',
            ),
          ),
        ],
      ),
    );
  }

  Widget _listColumn({
    required String eyebrow,
    required String title,
    required List<DirectoryStore> stores,
    required String badge,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: MoType.mono(
            11,
          ).copyWith(color: MoColors.caramel, letterSpacing: 1.8),
        ),
        const SizedBox(height: 12),
        Text(title, style: MoType.display(28, weight: FontWeight.w600)),
        const SizedBox(height: 18),
        for (final s in stores) ...[
          DirListRow(store: s, badge: badge),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _DesktopFooterCta extends StatelessWidget {
  const _DesktopFooterCta();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(MoSp.x7, 64, MoSp.x7, 80),
      decoration: const BoxDecoration(
        color: MoColors.creamSoft,
        border: Border(top: BorderSide(color: MoColors.border)),
      ),
      child: Column(
        children: [
          Text(
            '¿No encuentras lo que buscas?'.toUpperCase(),
            textAlign: TextAlign.center,
            style: MoType.mono(
              11,
            ).copyWith(color: MoColors.caramel, letterSpacing: 1.8),
          ),
          const SizedBox(height: 12),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: MoType.display(
                44,
                weight: FontWeight.w500,
              ).copyWith(color: MoColors.ink, letterSpacing: -1, height: 1.05),
              children: [
                const TextSpan(text: 'Tu vecina o vecino que vende algo,\n'),
                TextSpan(
                  text: 'quizás todavía no está acá.',
                  style: MoType.display(44, weight: FontWeight.w500).copyWith(
                    color: MoColors.ink,
                    fontStyle: FontStyle.italic,
                    letterSpacing: -1,
                    height: 1.05,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Recomiéndale MyOning. O créale tú la tienda (con su permiso, obvio).',
            textAlign: TextAlign.center,
            style: MoType.ui(14).copyWith(color: MoColors.inkSoft),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              GestureDetector(
                onTap: () => context.go('/login'),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: MoColors.ink,
                    borderRadius: BorderRadius.circular(MoR.pill),
                  ),
                  child: Text(
                    'Mandarle el link a alguien',
                    style: MoType.ui(
                      13.5,
                      weight: FontWeight.w700,
                    ).copyWith(color: Colors.white),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => context.go('/login'),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(MoR.pill),
                    border: Border.all(color: MoColors.border),
                  ),
                  child: Text(
                    'Quiero crear mi tienda',
                    style: MoType.ui(
                      13.5,
                      weight: FontWeight.w600,
                    ).copyWith(color: MoColors.ink),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DesktopFooterLine extends StatelessWidget {
  const _DesktopFooterLine();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MoSp.x7,
        vertical: MoSp.x7,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          RichText(
            text: TextSpan(
              style: MoType.ui(12).copyWith(color: MoColors.inkMuted),
              children: [
                TextSpan(
                  text: 'myoning',
                  style: MoType.ui(
                    12,
                    weight: FontWeight.w600,
                  ).copyWith(color: MoColors.caramel),
                ),
                const TextSpan(text: ' · tu vecina con su tiendita'),
              ],
            ),
          ),
          Text(
            '174 tiendas · 38 barrios · sin comisión',
            style: MoType.ui(12).copyWith(color: MoColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// MOBILE DIRECTORY (width < 1000)
// ═══════════════════════════════════════════════════════════════
class _MobileDirectory extends StatelessWidget {
  final _DirController c;
  const _MobileDirectory({required this.c});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        // Sticky search header.
        SliverPersistentHeader(
          pinned: true,
          delegate: _MobileSearchHeader(c: c),
        ),
        SliverToBoxAdapter(child: _MobileBody(c: c)),
      ],
    );
  }
}

class _MobileSearchHeader extends SliverPersistentHeaderDelegate {
  final _DirController c;
  _MobileSearchHeader({required this.c});

  @override
  double get maxExtent => 104;
  @override
  double get minExtent => 104;
  @override
  bool shouldRebuild(covariant _MobileSearchHeader oldDelegate) =>
      oldDelegate.c != c;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: const BoxDecoration(
        color: MoColors.cream,
        border: Border(bottom: BorderSide(color: MoColors.borderSoft)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'myoning',
                style: MoType.display(
                  14,
                  weight: FontWeight.w700,
                ).copyWith(color: MoColors.caramel),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => context.go('/tiendas/mapa'),
                child: Text(
                  '📍 Providencia ▾',
                  style: MoType.ui(11).copyWith(color: MoColors.inkSoft),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: MoColors.white,
              borderRadius: BorderRadius.circular(MoR.pill),
              border: Border.all(color: MoColors.border),
            ),
            child: Row(
              children: [
                Icon(Icons.search, size: 16, color: MoColors.inkMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: c.searchController,
                    onChanged: c.onQueryChanged,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: '¿Qué buscas? Tortas, sushi, plantas...',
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

class _MobileBody extends StatelessWidget {
  final _DirController c;
  const _MobileBody({required this.c});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _MobileHero(),
        _MobileFilters(c: c),
        if (c.hasFilter)
          _MobileResults(c: c)
        else ...[
          _MobileThisWeek(),
          _MobileNeighborhoods(c: c),
          _MobileCategories(c: c),
          const _MobileNearbyList(),
        ],
        const _MobileBottomCta(),
        const SizedBox(height: 80),
      ],
    );
  }
}

/// Results view (mobile): match count + "Limpiar filtros", then a column of
/// list rows, or a friendly empty state.
class _MobileResults extends StatelessWidget {
  final _DirController c;
  const _MobileResults({required this.c});

  @override
  Widget build(BuildContext context) {
    final results = c.filtered;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Resultados · ${results.length} '
                  '${results.length == 1 ? 'tienda' : 'tiendas'}',
                  style: MoType.ui(
                    13,
                    weight: FontWeight.w700,
                  ).copyWith(color: MoColors.ink),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: c.onClear,
                child: Text(
                  'Limpiar filtros',
                  style: MoType.ui(
                    12,
                    weight: FontWeight.w600,
                  ).copyWith(color: MoColors.caramelDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (results.isEmpty)
            const _DirEmptyState()
          else
            for (final s in results) ...[
              DirListRow(store: s, mobile: true),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _MobileHero extends StatelessWidget {
  const _MobileHero();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '174 tiendas activas'.toUpperCase(),
            style: MoType.mono(
              10,
            ).copyWith(color: MoColors.caramel, letterSpacing: 1.6),
          ),
          const SizedBox(height: 6),
          RichText(
            text: TextSpan(
              style: MoType.display(
                32,
                weight: FontWeight.w500,
              ).copyWith(color: MoColors.ink, letterSpacing: -0.8, height: 1.0),
              children: [
                const TextSpan(text: '¿Qué '),
                TextSpan(
                  text: 'está horneando',
                  style: MoType.display(32, weight: FontWeight.w500).copyWith(
                    color: MoColors.ink,
                    fontStyle: FontStyle.italic,
                    letterSpacing: -0.8,
                    height: 1.0,
                  ),
                ),
                const TextSpan(text: ' tu barrio?'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileFilters extends StatelessWidget {
  final _DirController c;
  const _MobileFilters({required this.c});

  @override
  Widget build(BuildContext context) {
    const filters = DirQuickFilter.values;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Row(
        children: [
          for (var i = 0; i < filters.length; i++) ...[
            _FilterPill(
              label: filters[i].label,
              active: c.quickFilter == filters[i],
              whiteWhenIdle: true,
              onTap: () => c.onToggleQuick(filters[i]),
            ),
            if (i != filters.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

/// Mobile section header (small caramel eyebrow + Fraunces title).
class _MobileSectionHead extends StatelessWidget {
  final String eyebrow;
  final String title;
  final bool divider;
  const _MobileSectionHead({
    required this.eyebrow,
    required this.title,
    this.divider = false,
  });

  @override
  Widget build(BuildContext context) {
    final head = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: MoType.ui(
            10,
            weight: FontWeight.w700,
          ).copyWith(color: MoColors.caramel, letterSpacing: 1.4),
        ),
        const SizedBox(height: 4),
        Text(title, style: MoType.display(22, weight: FontWeight.w600)),
      ],
    );
    if (!divider) return head;
    return Container(
      padding: const EdgeInsets.only(bottom: 12),
      margin: const EdgeInsets.only(bottom: 2),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: MoColors.borderSoft)),
      ),
      child: head,
    );
  }
}

/// "Esta semana" — horizontal scroll of image cards.
class _MobileThisWeek extends StatelessWidget {
  const _MobileThisWeek();

  @override
  Widget build(BuildContext context) {
    final stores = kDirectoryStores.take(5).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: _MobileSectionHead(
              eyebrow: 'Esta semana',
              title: 'Lo más pedido en tu zona',
            ),
          ),
          SizedBox(
            height: 220,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              itemCount: stores.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) => _MobileWeekCard(store: stores[i]),
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileWeekCard extends StatelessWidget {
  final DirectoryStore store;
  const _MobileWeekCard({required this.store});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push('/${store.id}'),
      child: SizedBox(
        width: 220,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 4:3 image.
            AspectRatio(
              aspectRatio: 4 / 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(MoR.md),
                child: Container(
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
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(MoR.sm),
                            ),
                            child: Text(
                              store.badge!.toUpperCase(),
                              style: MoType.ui(9, weight: FontWeight.w700)
                                  .copyWith(
                                    color: MoColors.ink,
                                    letterSpacing: 0.6,
                                  ),
                            ),
                          ),
                        ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(MoR.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: store.open
                                      ? MoColors.wa
                                      : MoColors.inkMuted,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                store.open ? 'Abierta' : 'Cerrada',
                                style: MoType.ui(10, weight: FontWeight.w700)
                                    .copyWith(
                                      color: store.open
                                          ? MoColors.successInk
                                          : MoColors.inkMuted,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              store.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MoType.ui(13.5, weight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(
              '${store.cat} · ${store.neighborhood}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MoType.ui(11).copyWith(color: MoColors.inkMuted),
            ),
            const SizedBox(height: 4),
            RichText(
              text: TextSpan(
                style: MoType.ui(11).copyWith(color: MoColors.inkSoft),
                children: [
                  TextSpan(
                    text: '${store.rating} ★',
                    style: MoType.ui(
                      11,
                      weight: FontWeight.w700,
                    ).copyWith(color: MoColors.inkSoft),
                  ),
                  TextSpan(text: ' · ${store.sales} ventas'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Por barrio" — 2-col grid (first 6).
class _MobileNeighborhoods extends StatelessWidget {
  final _DirController c;
  const _MobileNeighborhoods({required this.c});

  @override
  Widget build(BuildContext context) {
    final hoods = kDirNeighborhoods.take(6).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 12, bottom: 14),
            child: _MobileSectionHead(
              eyebrow: 'Por barrio',
              title: 'Tu barrio primero',
              divider: true,
            ),
          ),
          GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.6,
            children: [
              for (final n in hoods)
                DirNeighborhoodCard(
                  neighborhood: n,
                  compact: true,
                  active: c.neighborhoodId == n.id,
                  onTap: () => c.onToggleNeighborhood(n.id),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Por categoría" — horizontal scroll.
class _MobileCategories extends StatelessWidget {
  final _DirController c;
  const _MobileCategories({required this.c});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: _MobileSectionHead(
              eyebrow: 'Por categoría',
              title: '¿Qué te late?',
            ),
          ),
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              itemCount: kDirCategories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => SizedBox(
                width: 120,
                child: DirCategoryCard(
                  category: kDirCategories[i],
                  compact: true,
                  active: c.categoryId == kDirCategories[i].id,
                  onTap: () => c.onToggleCategory(kDirCategories[i].id),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact "Cerca tuyo" list.
class _MobileNearbyList extends StatelessWidget {
  const _MobileNearbyList();

  @override
  Widget build(BuildContext context) {
    // The "rest" of the directory after the "Esta semana" picks (first 5).
    final stores = kDirectoryStores.sublist(5);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 12, bottom: 12),
            child: _MobileSectionHead(
              eyebrow: 'Todas las tiendas',
              title: 'Cerca tuyo',
              divider: true,
            ),
          ),
          for (final s in stores) ...[
            DirListRow(store: s, mobile: true),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _MobileBottomCta extends StatelessWidget {
  const _MobileBottomCta();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      decoration: BoxDecoration(
        color: MoColors.ink,
        borderRadius: BorderRadius.circular(MoR.lg),
      ),
      child: Column(
        children: [
          Text(
            '¿Tú vendes algo?'.toUpperCase(),
            textAlign: TextAlign.center,
            style: MoType.mono(
              10,
            ).copyWith(color: MoColors.caramel, letterSpacing: 1.4),
          ),
          const SizedBox(height: 10),
          Text(
            'Pon tu tiendita en este listado.',
            textAlign: TextAlign.center,
            style: MoType.display(
              22,
              weight: FontWeight.w500,
            ).copyWith(color: Colors.white, height: 1.15),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => context.go('/login'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              decoration: BoxDecoration(
                color: MoColors.cream,
                borderRadius: BorderRadius.circular(MoR.pill),
              ),
              child: Text(
                'Crear mi tienda gratis →',
                style: MoType.ui(
                  12.5,
                  weight: FontWeight.w700,
                ).copyWith(color: MoColors.ink),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
