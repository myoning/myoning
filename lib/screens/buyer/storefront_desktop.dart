import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/cart.dart';
import '../../data/models/product.dart';
import '../../data/models/store.dart';
import '../../data/providers.dart';
import '../../services/cart_controller.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../util/clp.dart';
import '../../util/initials.dart';
import '../../widgets/mo_avatar.dart';
import '../../widgets/mo_card.dart';
import '../../widgets/mo_shimmer.dart';
import '../../widgets/mo_stars.dart';
import '../../widgets/mo_status_badge.dart';
import 'cart_sheet.dart';
import 'empty_store.dart';
import 'product_detail_screen.dart';

/// The storefront switches to this desktop layout at or above this width.
/// Matches the admin/directory breakpoint so the whole app flips together.
const double kStorefrontDesktopBreakpoint = 1100;

enum _Filter { todo, disponible, encargo, agotado }

/// Desktop "Vitrina premium" (design V2): a fixed left sidebar with the store
/// profile + a sticky order summary, and a scrollable catalog on the right
/// with status filters, a featured hero, and a dense product grid with hover
/// quick-add. The mobile storefront is untouched — this is only built at
/// >= [kStorefrontDesktopBreakpoint].
class StorefrontDesktopView extends ConsumerStatefulWidget {
  final Store store;
  const StorefrontDesktopView({super.key, required this.store});

  @override
  ConsumerState<StorefrontDesktopView> createState() =>
      _StorefrontDesktopViewState();
}

class _StorefrontDesktopViewState extends ConsumerState<StorefrontDesktopView> {
  int tab = 0; // 0 = Productos, 1 = Reseñas, 2 = Sobre
  _Filter filter = _Filter.todo;

  Store get store => widget.store;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MoColors.cream,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: 320, child: _Sidebar(store: store)),
          const VerticalDivider(width: 1, thickness: 1, color: MoColors.border),
          Expanded(
            child: Column(
              children: [
                _topBar(),
                Expanded(child: _tabBody()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- Top utility bar: tabs + share -------------------------------------

  Widget _topBar() {
    final labels = ['Productos', 'Reseñas (${store.reviewCount})', 'Sobre'];

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: MoSp.x8,
        vertical: MoSp.x4,
      ),
      decoration: const BoxDecoration(
        color: MoColors.cream,
        border: Border(bottom: BorderSide(color: MoColors.borderSoft)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            _TabChip(
              label: labels[i],
              active: tab == i,
              onTap: () => setState(() => tab = i),
            ),
          const Spacer(),
          OutlinedButton.icon(
            onPressed: _share,
            icon: const Icon(Icons.ios_share, size: 15),
            label: const Text('Compartir'),
            style: OutlinedButton.styleFrom(
              foregroundColor: MoColors.inkSoft,
              side: const BorderSide(color: MoColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(MoR.md),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabBody() {
    return switch (tab) {
      1 => _reviewsView(),
      2 => _aboutView(),
      _ => _productsView(),
    };
  }

  // ---- Productos ----------------------------------------------------------

  Widget _productsView() {
    final productsSnap = ref.watch(productsProvider(store.slug));

    return productsSnap.when(
      loading: _productsShimmer,
      error: (_, _) => EmptyStore.noProducts(store: store),
      data: (snap) {
        final all = snap.data;
        if (all.isEmpty) return EmptyStore.noProducts(store: store);

        final filtered = all
            .where((p) => _matches(p, filter))
            .toList(growable: false);
        final featured = _firstBuyable(all);

        return CustomScrollView(
          slivers: [
            if (store.leadsExhausted)
              const SliverToBoxAdapter(child: _LeadsBanner()),
            SliverToBoxAdapter(child: _filterChips(all)),
            if (filter == _Filter.todo && featured != null)
              SliverToBoxAdapter(
                child: _Hero(
                  store: store,
                  product: featured,
                  onAdd: () => _handleProduct(featured),
                ),
              ),
            SliverToBoxAdapter(child: _gridLabel(filtered.length)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(MoSp.x8, 0, MoSp.x8, MoSp.x7),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 300,
                  mainAxisSpacing: MoSp.x5,
                  crossAxisSpacing: MoSp.x5,
                  childAspectRatio: 0.80,
                ),
                delegate: SliverChildBuilderDelegate((context, i) {
                  final p = filtered[i];
                  return _VitrinaCard(
                    key: ValueKey(p.id),
                    product: p,
                    onTap: () => _handleProduct(p),
                  );
                }, childCount: filtered.length),
              ),
            ),
            const SliverToBoxAdapter(child: _Footer()),
          ],
        );
      },
    );
  }

  Widget _filterChips(List<Product> all) {
    final chips = <(_Filter, String)>[
      (_Filter.todo, 'Todo'),
      if (all.any((p) => _matches(p, _Filter.disponible)))
        (_Filter.disponible, 'Disponible'),
      if (all.any((p) => _matches(p, _Filter.encargo)))
        (_Filter.encargo, 'Por encargo'),
      if (all.any((p) => _matches(p, _Filter.agotado)))
        (_Filter.agotado, 'Agotado'),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x8, MoSp.x5, MoSp.x8, 0),
      child: Wrap(
        spacing: MoSp.x2,
        runSpacing: MoSp.x2,
        children: [
          for (final (f, label) in chips)
            _FilterChipBtn(
              label: label,
              active: filter == f,
              onTap: () => setState(() => filter = f),
            ),
        ],
      ),
    );
  }

  Widget _gridLabel(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x8, MoSp.x6, MoSp.x8, MoSp.x3),
      child: Text(
        'CATÁLOGO · $count ${count == 1 ? 'producto' : 'productos'}',
        style: MoType.ui(
          12,
          weight: FontWeight.w700,
        ).copyWith(color: MoColors.inkSoft, letterSpacing: 1.4),
      ),
    );
  }

  Widget _productsShimmer() {
    return GridView.builder(
      padding: const EdgeInsets.all(MoSp.x8),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 300,
        mainAxisSpacing: MoSp.x5,
        crossAxisSpacing: MoSp.x5,
        childAspectRatio: 0.80,
      ),
      itemCount: 6,
      itemBuilder: (_, _) => MoShimmer.productCard(),
    );
  }

  // ---- Reseñas ------------------------------------------------------------

  Widget _reviewsView() {
    final reviewsSnap = ref.watch(reviewsProvider(store.slug));
    return reviewsSnap.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: MoColors.caramel),
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (snap) {
        final reviews = snap.data;
        if (reviews.isEmpty) {
          return Center(
            child: Text(
              'Aún no hay reseñas.',
              style: MoType.ui(13).copyWith(color: MoColors.inkMuted),
            ),
          );
        }
        return _centeredColumn(
          ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: MoSp.x6),
            itemCount: reviews.length,
            separatorBuilder: (_, _) => const SizedBox(height: MoSp.x3),
            itemBuilder: (context, i) {
              final r = reviews[i];
              return MoCard(
                padding: const EdgeInsets.all(MoSp.x4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        MoAvatar(
                          initials: r.authorInitials,
                          size: MoAvatarSize.small,
                        ),
                        const SizedBox(width: MoSp.x2),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.authorName,
                                style: MoType.ui(13, weight: FontWeight.w600),
                              ),
                              Text(
                                r.productName,
                                style: MoType.ui(
                                  11,
                                ).copyWith(color: MoColors.inkMuted),
                              ),
                            ],
                          ),
                        ),
                        MoStars(rating: r.rating.toDouble()),
                      ],
                    ),
                    const SizedBox(height: MoSp.x3),
                    Text(
                      r.text,
                      style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
                    ),
                    if (r.reply != null) ...[
                      const SizedBox(height: MoSp.x3),
                      Container(
                        padding: const EdgeInsets.all(MoSp.x3),
                        decoration: BoxDecoration(
                          color: MoColors.creamSoft,
                          borderRadius: BorderRadius.circular(MoR.sm),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.reply,
                              size: 14,
                              color: MoColors.inkMuted,
                            ),
                            const SizedBox(width: MoSp.x2),
                            Expanded(
                              child: Text(
                                r.reply!,
                                style: MoType.ui(12).copyWith(
                                  color: MoColors.inkSoft,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  // ---- Sobre --------------------------------------------------------------

  Widget _aboutView() {
    return _centeredColumn(
      SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: MoSp.x7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sobre', style: MoType.display(20, weight: FontWeight.w600)),
            const SizedBox(height: MoSp.x3),
            Text(
              store.bio,
              style: MoType.ui(
                14,
              ).copyWith(color: MoColors.inkSoft, height: 1.6),
            ),
            const SizedBox(height: MoSp.x6),
            _aboutSection(
              'Atención',
              'Días: ${store.openingDays.join(', ')}\nHorario de retiro: ${store.pickupHours}',
            ),
            const SizedBox(height: MoSp.x4),
            _aboutSection('Política', store.policy),
          ],
        ),
      ),
    );
  }

  Widget _aboutSection(String title, String body) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: MoType.ui(
            9,
            weight: FontWeight.w700,
          ).copyWith(color: MoColors.inkMuted, letterSpacing: 1.2),
        ),
        const SizedBox(height: 6),
        Text(
          body,
          style: MoType.ui(13).copyWith(color: MoColors.inkSoft, height: 1.5),
        ),
      ],
    );
  }

  /// Constrains text-heavy tabs (reviews / about) to a readable column so they
  /// don't stretch across the wide catalog area.
  Widget _centeredColumn(Widget child) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: MoSp.x8),
          child: child,
        ),
      ),
    );
  }

  // ---- Actions ------------------------------------------------------------

  bool _matches(Product p, _Filter f) {
    return switch (f) {
      _Filter.todo => true,
      _Filter.disponible =>
        p.status == MoStatus.available || p.status == MoStatus.lowstock,
      _Filter.encargo => p.status == MoStatus.oncommission,
      _Filter.agotado => p.status == MoStatus.soldout,
    };
  }

  Product? _firstBuyable(List<Product> all) {
    for (final p in all) {
      if (p.status == MoStatus.available ||
          p.status == MoStatus.lowstock ||
          p.status == MoStatus.oncommission) {
        return p;
      }
    }
    return null;
  }

  void _handleProduct(Product p) {
    if (p.status == MoStatus.soldout) return;
    // Products with variants or pickup slots need the detail screen to choose;
    // simple products get a one-tap quick-add. (Detail-on-desktop polish is a
    // follow-up — the demo catalog is all simple products.)
    if (p.hasVariants || p.hasSlots) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProductDetailScreen(store: store, product: p),
        ),
      );
      return;
    }
    ref.read(cartProvider.notifier).add(p);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Agregado al pedido · ${p.name}'),
          duration: const Duration(milliseconds: 1400),
          behavior: SnackBarBehavior.floating,
          backgroundColor: MoColors.ink,
        ),
      );
  }

  void _share() {
    final url = Uri.base
        .replace(path: '/${store.slug}', query: null, fragment: null)
        .toString();
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Link copiado · $url'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}

// ===========================================================================
// Sidebar
// ===========================================================================

class _Sidebar extends ConsumerWidget {
  final Store store;
  const _Sidebar({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);

    return Container(
      color: MoColors.cream,
      padding: const EdgeInsets.fromLTRB(MoSp.x6, MoSp.x7, MoSp.x6, MoSp.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'myoning',
            style: MoType.display(
              15,
              weight: FontWeight.w700,
            ).copyWith(color: MoColors.caramel),
          ),
          const SizedBox(height: MoSp.x7),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _avatar(),
                  const SizedBox(height: MoSp.x4),
                  Text(
                    store.name,
                    style: MoType.display(24, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: MoSp.x2),
                  Text(
                    store.description,
                    style: MoType.ui(
                      12.5,
                    ).copyWith(color: MoColors.inkSoft, height: 1.5),
                  ),
                  const SizedBox(height: MoSp.x5),
                  _stats(),
                  const SizedBox(height: MoSp.x4),
                  _deliveryBox(),
                ],
              ),
            ),
          ),
          const SizedBox(height: MoSp.x4),
          _CartBlock(
            cart: cart,
            onReview: () => CartSheet.open(context, slug: store.slug),
          ),
        ],
      ),
    );
  }

  Widget _avatar() {
    return Container(
      width: 88,
      height: 88,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [store.bgColor, MoColors.caramelDark],
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: MoColors.caramel.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Text(
        initials(store.name),
        style: MoType.display(
          30,
          weight: FontWeight.w600,
        ).copyWith(color: MoColors.white),
      ),
    );
  }

  Widget _stats() {
    final tiles = <(String, String)>[
      ('${store.rating} ★', 'rating'),
      ('${store.salesCount}', 'pedidos'),
      ('${store.reviewCount}', 'reseñas'),
      (
        store.yearsActive > 0 ? '${store.yearsActive} años' : 'Nueva',
        'en myoning',
      ),
    ];
    return Container(
      padding: const EdgeInsets.only(top: MoSp.x4),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: MoColors.borderSoft)),
      ),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 2.6,
        mainAxisSpacing: MoSp.x3,
        children: [
          for (final (value, label) in tiles)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: MoType.display(17, weight: FontWeight.w700)),
                Text(
                  label,
                  style: MoType.ui(10.5).copyWith(color: MoColors.inkMuted),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _deliveryBox() {
    final schedule = store.openingDays.isEmpty
        ? store.pickupHours
        : '${store.openingDays.join(', ')} · ${store.pickupHours}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(MoSp.x3),
      decoration: BoxDecoration(
        color: MoColors.creamSoft,
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ENTREGA',
            style: MoType.ui(
              10,
              weight: FontWeight.w700,
            ).copyWith(color: MoColors.caramel, letterSpacing: 1.2),
          ),
          const SizedBox(height: 4),
          Text(
            '${store.building} · ${store.city}',
            style: MoType.ui(12.5).copyWith(color: MoColors.ink),
          ),
          if (schedule.trim().isNotEmpty)
            Text(
              schedule,
              style: MoType.ui(12).copyWith(color: MoColors.inkMuted),
            ),
        ],
      ),
    );
  }
}

class _CartBlock extends StatelessWidget {
  final Cart cart;
  final VoidCallback onReview;
  const _CartBlock({required this.cart, required this.onReview});

  @override
  Widget build(BuildContext context) {
    final empty = cart.isEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(MoSp.x4),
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
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TU PEDIDO',
                style: MoType.ui(10, weight: FontWeight.w700).copyWith(
                  color: MoColors.white.withValues(alpha: 0.6),
                  letterSpacing: 1.4,
                ),
              ),
              if (!empty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: MoColors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(MoR.sm),
                  ),
                  child: Text(
                    '${cart.itemCount} ítems',
                    style: MoType.ui(
                      10.5,
                      weight: FontWeight.w700,
                    ).copyWith(color: MoColors.white),
                  ),
                ),
            ],
          ),
          const SizedBox(height: MoSp.x3),
          if (empty)
            Text(
              'Aún no agregas nada.',
              style: MoType.ui(
                12.5,
              ).copyWith(color: MoColors.white.withValues(alpha: 0.7)),
            )
          else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  'Total',
                  style: MoType.ui(
                    11.5,
                  ).copyWith(color: MoColors.white.withValues(alpha: 0.75)),
                ),
                Text(
                  clp(cart.subtotal),
                  style: MoType.display(
                    22,
                    weight: FontWeight.w700,
                  ).copyWith(color: MoColors.white),
                ),
              ],
            ),
            const SizedBox(height: MoSp.x3),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onReview,
                icon: const Icon(Icons.chat_bubble_outline, size: 16),
                label: const Text('Revisar y enviar'),
                style: FilledButton.styleFrom(
                  backgroundColor: MoColors.wa,
                  foregroundColor: MoColors.white,
                  padding: const EdgeInsets.symmetric(vertical: MoSp.x3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(MoR.md),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ===========================================================================
// Hero (featured product)
// ===========================================================================

class _Hero extends StatelessWidget {
  final Store store;
  final Product product;
  final VoidCallback onAdd;
  const _Hero({
    required this.store,
    required this.product,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final lowStock = product.status == MoStatus.lowstock;
    return Container(
      margin: const EdgeInsets.fromLTRB(MoSp.x8, MoSp.x5, MoSp.x8, 0),
      padding: const EdgeInsets.all(MoSp.x7),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [store.bgColor, MoColors.caramelSoft],
        ),
        borderRadius: BorderRadius.circular(MoR.lg),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'DESTACADO',
                  style: MoType.ui(
                    11,
                    weight: FontWeight.w700,
                  ).copyWith(color: MoColors.caramelDark, letterSpacing: 1.4),
                ),
                const SizedBox(height: 6),
                Text(
                  product.name,
                  style: MoType.display(30, weight: FontWeight.w600),
                ),
                const SizedBox(height: MoSp.x2),
                Text(
                  product.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MoType.ui(
                    14,
                  ).copyWith(color: MoColors.inkSoft, height: 1.5),
                ),
                const SizedBox(height: MoSp.x4),
                Row(
                  children: [
                    Text(
                      clp(product.price),
                      style: MoType.display(22, weight: FontWeight.w700),
                    ),
                    const SizedBox(width: MoSp.x3),
                    FilledButton(
                      onPressed: onAdd,
                      style: FilledButton.styleFrom(
                        backgroundColor: MoColors.ink,
                        foregroundColor: MoColors.cream,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(MoR.pill),
                        ),
                      ),
                      child: const Text('Agregar al pedido'),
                    ),
                    if (lowStock) ...[
                      const SizedBox(width: MoSp.x3),
                      Text(
                        'quedan ${product.stock}',
                        style: MoType.ui(11).copyWith(
                          color: MoColors.caramelDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: MoSp.x6),
          ClipRRect(
            borderRadius: BorderRadius.circular(MoR.md),
            child: SizedBox(
              width: 168,
              height: 168,
              child: _FillImage(
                url: product.imageUrl,
                gradient: product.gradient,
                radius: BorderRadius.circular(MoR.md),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// Product card with hover quick-add
// ===========================================================================

class _VitrinaCard extends StatefulWidget {
  final Product product;
  final VoidCallback onTap;
  const _VitrinaCard({super.key, required this.product, required this.onTap});

  @override
  State<_VitrinaCard> createState() => _VitrinaCardState();
}

class _VitrinaCardState extends State<_VitrinaCard> {
  bool hover = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final soldout = p.status == MoStatus.soldout;
    final lifted = hover && !soldout;

    return MouseRegion(
      cursor: soldout ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: GestureDetector(
        onTap: soldout ? null : widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          transform: lifted
              ? Matrix4.translationValues(0, -3, 0)
              : Matrix4.identity(),
          decoration: BoxDecoration(
            color: MoColors.white,
            borderRadius: BorderRadius.circular(MoR.lg),
            border: Border.all(color: MoColors.border),
            boxShadow: lifted
                ? [
                    BoxShadow(
                      color: MoColors.ink.withValues(alpha: 0.10),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ]
                : null,
          ),
          child: Opacity(
            opacity: soldout ? 0.6 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _FillImage(
                        url: p.imageUrl,
                        gradient: p.gradient,
                        radius: const BorderRadius.vertical(
                          top: Radius.circular(MoR.lg),
                        ),
                      ),
                      Positioned(
                        top: MoSp.x3,
                        left: MoSp.x3,
                        child: MoStatusBadge(
                          status: p.status,
                          label: p.status == MoStatus.lowstock
                              ? 'Quedan ${p.stock}'
                              : null,
                        ),
                      ),
                      if (lifted && !soldout)
                        Positioned(
                          right: MoSp.x3,
                          bottom: MoSp.x3,
                          child: _QuickAddButton(onTap: widget.onTap),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      MoSp.x4,
                      MoSp.x3,
                      MoSp.x4,
                      MoSp.x4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: MoType.ui(14.5, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          p.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MoType.ui(
                            12,
                          ).copyWith(color: MoColors.inkMuted),
                        ),
                        const Spacer(),
                        Text(
                          clp(p.price),
                          style: MoType.display(17, weight: FontWeight.w700),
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
    );
  }
}

class _QuickAddButton extends StatelessWidget {
  final VoidCallback onTap;
  const _QuickAddButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MoColors.wa,
      borderRadius: BorderRadius.circular(MoR.pill),
      elevation: 4,
      shadowColor: MoColors.wa.withValues(alpha: 0.4),
      child: InkWell(
        borderRadius: BorderRadius.circular(MoR.pill),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: MoSp.x3,
            vertical: MoSp.x2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.add, size: 15, color: MoColors.white),
              const SizedBox(width: 4),
              Text(
                'Agregar',
                style: MoType.ui(
                  12,
                  weight: FontWeight.w700,
                ).copyWith(color: MoColors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// Small shared pieces
// ===========================================================================

class _FillImage extends StatelessWidget {
  final String? url;
  final List<Color> gradient;
  final BorderRadius radius;
  const _FillImage({
    required this.url,
    required this.gradient,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient.isNotEmpty
              ? gradient
              : const [Color(0xFF6B4226), Color(0xFF3E2615)],
        ),
      ),
    );

    final Widget child = (url != null && url!.isNotEmpty)
        ? CachedNetworkImage(
            imageUrl: url!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            placeholder: (_, _) => fallback,
            errorWidget: (_, _, _) => fallback,
          )
        : fallback;

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox.expand(child: child),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _TabChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: MoSp.x2),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: MoSp.x3,
            vertical: MoSp.x2,
          ),
          decoration: BoxDecoration(
            color: active ? MoColors.caramelSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(MoR.pill),
          ),
          child: Text(
            label,
            style: MoType.ui(
              13,
              weight: active ? FontWeight.w700 : FontWeight.w500,
            ).copyWith(color: active ? MoColors.caramelDark : MoColors.inkSoft),
          ),
        ),
      ),
    );
  }
}

class _FilterChipBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _FilterChipBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: MoSp.x3, vertical: 7),
        decoration: BoxDecoration(
          color: active ? MoColors.ink : Colors.transparent,
          borderRadius: BorderRadius.circular(MoR.pill),
          border: Border.all(color: active ? MoColors.ink : MoColors.border),
        ),
        child: Text(
          label,
          style: MoType.ui(
            12,
            weight: FontWeight.w500,
          ).copyWith(color: active ? MoColors.cream : MoColors.inkSoft),
        ),
      ),
    );
  }
}

class _LeadsBanner extends StatelessWidget {
  const _LeadsBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(MoSp.x8, MoSp.x5, MoSp.x8, 0),
      padding: const EdgeInsets.all(MoSp.x3),
      decoration: BoxDecoration(
        color: MoColors.warnBg,
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Row(
        children: [
          const Text('⏳', style: TextStyle(fontSize: 18)),
          const SizedBox(width: MoSp.x2),
          Expanded(
            child: Text(
              'Esta tienda está completa este mes. Vuelve el primero del mes que viene.',
              style: MoType.ui(12).copyWith(color: MoColors.warnInk),
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x8, MoSp.x6, MoSp.x8, MoSp.x9),
      child: Column(
        children: [
          const Divider(color: MoColors.borderSoft),
          const SizedBox(height: MoSp.x4),
          Text(
            'myoning',
            style: MoType.display(
              14,
              weight: FontWeight.w600,
            ).copyWith(color: MoColors.caramel),
          ),
          const SizedBox(height: 2),
          Text(
            'tu vecina con su tiendita',
            style: MoType.ui(12).copyWith(color: MoColors.inkMuted),
          ),
        ],
      ),
    );
  }
}
