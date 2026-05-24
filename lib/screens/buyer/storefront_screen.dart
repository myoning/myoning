import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import '../../widgets/mo_product_image.dart';
import '../../widgets/mo_shimmer.dart';
import '../../widgets/mo_stars.dart';
import '../../widgets/mo_status_badge.dart';
import 'cart_sheet.dart';
import 'empty_store.dart';
import 'storefront_desktop.dart';

class StorefrontScreen extends ConsumerStatefulWidget {
  final String slug;
  const StorefrontScreen({super.key, required this.slug});

  @override
  ConsumerState<StorefrontScreen> createState() => _StorefrontScreenState();
}

class _StorefrontScreenState extends ConsumerState<StorefrontScreen> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final storeSnap = ref.watch(storeProvider(widget.slug));

    return storeSnap.when(
      loading: () => const Scaffold(
        backgroundColor: MoColors.cream,
        body: _StorefrontShimmer(),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: MoColors.cream,
        body: EmptyStore.notFound(slug: widget.slug),
      ),
      data: (snap) {
        final store = snap.data;
        if (store == null) {
          return Scaffold(
            backgroundColor: MoColors.cream,
            body: EmptyStore.notFound(slug: widget.slug),
          );
        }
        if (store.isPaused) {
          return Scaffold(
            backgroundColor: MoColors.cream,
            body: EmptyStore.paused(store: store),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= kStorefrontDesktopBreakpoint) {
              return StorefrontDesktopView(store: store);
            }
            return _mobileScaffold(store);
          },
        );
      },
    );
  }

  Widget _mobileScaffold(Store store) {
    final productsSnap = ref.watch(productsProvider(widget.slug));
    final reviewsSnap = ref.watch(reviewsProvider(widget.slug));
    final cart = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: MoColors.cream,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _Header(store: store)),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabsHeader(
              current: tab,
              reviewCount: store.reviewCount,
              onTap: (i) => setState(() => tab = i),
            ),
          ),
          if (store.leadsExhausted)
            SliverToBoxAdapter(child: _LeadsExhaustedBanner()),
          if (tab == 0)
            productsSnap.when(
              loading: () => SliverPadding(
                padding: const EdgeInsets.all(MoSp.x4),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: MoSp.x3,
                    mainAxisSpacing: MoSp.x3,
                    childAspectRatio: 0.74,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, _) => MoShimmer.productCard(),
                    childCount: 4,
                  ),
                ),
              ),
              error: (e, _) =>
                  const SliverToBoxAdapter(child: SizedBox.shrink()),
              data: (snap) => snap.data.isEmpty
                  ? SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyStore.noProducts(store: store),
                    )
                  : SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        MoSp.x4,
                        MoSp.x4,
                        MoSp.x4,
                        120,
                      ),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: MoSp.x3,
                              mainAxisSpacing: MoSp.x3,
                              childAspectRatio: 0.66,
                            ),
                        delegate: SliverChildBuilderDelegate((ctx, i) {
                          final p = snap.data[i];
                          return _ProductCard(
                            product: p,
                            disabled: store.leadsExhausted,
                            onTap: () => _openDetail(context, store, p),
                          );
                        }, childCount: snap.data.length),
                      ),
                    ),
            ),
          if (tab == 1)
            reviewsSnap.when(
              loading: () => const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(MoSp.x4),
                  child: Column(children: [SizedBox(height: 12)]),
                ),
              ),
              error: (e, _) =>
                  const SliverToBoxAdapter(child: SizedBox.shrink()),
              data: (snap) => SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  MoSp.x4,
                  MoSp.x4,
                  MoSp.x4,
                  120,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((ctx, i) {
                    final r = snap.data[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: MoSp.x3),
                      child: MoCard(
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        r.authorName,
                                        style: MoType.ui(
                                          13,
                                          weight: FontWeight.w600,
                                        ),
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
                              style: MoType.ui(
                                13,
                              ).copyWith(color: MoColors.inkSoft),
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
                                    Icon(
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
                      ),
                    );
                  }, childCount: snap.data.length),
                ),
              ),
            ),
          if (tab == 2) SliverToBoxAdapter(child: _AboutTab(store: store)),
        ],
      ),
      bottomSheet: cart.isEmpty
          ? null
          : _CartCta(
              itemCount: cart.itemCount,
              total: cart.subtotal,
              slug: widget.slug,
            ),
    );
  }

  void _openDetail(BuildContext context, Store store, Product p) {
    // Declarative go_router sub-route (URL = /<slug>/p/<id>). Using `go` (not
    // imperative `push`) keeps every navigation URL-driven, so the browser /
    // edge-swipe back/forward maps 1:1 to history entries. Imperative `push`
    // does NOT reflect in the URL on web by default, which desynced history
    // and double-fired the back/forward gestures.
    context.go('/${store.slug}/p/${p.id}', extra: (store, p));
  }
}

class _Header extends StatelessWidget {
  final Store store;
  const _Header({required this.store});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(MoSp.x4, MoSp.x6, MoSp.x4, MoSp.x4),
      color: store.bgColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MoAvatar(
                initials: initials(store.name),
                size: MoAvatarSize.large,
              ),
              const SizedBox(width: MoSp.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      store.name,
                      style: MoType.display(22, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.star, size: 13, color: MoColors.starGold),
                        const SizedBox(width: 3),
                        Text(
                          '${store.rating}',
                          style: MoType.ui(11, weight: FontWeight.w600),
                        ),
                        Text(
                          '  ·  ${store.salesCount} ventas  ·  ${store.yearsActive} años en el edificio',
                          style: MoType.ui(
                            11,
                          ).copyWith(color: MoColors.inkSoft),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: MoSp.x3),
          Text(
            store.description,
            style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
          ),
          const SizedBox(height: MoSp.x3),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: MoSp.x3,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(MoR.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 12,
                  color: MoColors.inkSoft,
                ),
                const SizedBox(width: 4),
                Text(
                  '${store.building} · ${store.city}',
                  style: MoType.ui(
                    11,
                    weight: FontWeight.w500,
                  ).copyWith(color: MoColors.inkSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabsHeader extends SliverPersistentHeaderDelegate {
  final int current;
  final int reviewCount;
  final ValueChanged<int> onTap;

  _TabsHeader({
    required this.current,
    required this.reviewCount,
    required this.onTap,
  });

  @override
  double get maxExtent => 48;
  @override
  double get minExtent => 48;
  @override
  bool shouldRebuild(covariant _TabsHeader oldDelegate) =>
      oldDelegate.current != current;

  @override
  Widget build(_, _, _) {
    final labels = ['Productos', 'Reseñas ($reviewCount)', 'Sobre'];
    return Container(
      color: MoColors.cream,
      padding: const EdgeInsets.symmetric(horizontal: MoSp.x4),
      alignment: Alignment.centerLeft,
      child: Row(
        children: List.generate(labels.length, (i) {
          final active = i == current;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap(i),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: MoSp.x3,
                vertical: MoSp.x2,
              ),
              margin: const EdgeInsets.only(right: MoSp.x2),
              decoration: BoxDecoration(
                color: active ? MoColors.caramelSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(MoR.pill),
              ),
              child: Text(
                labels[i],
                style:
                    MoType.ui(
                      12,
                      weight: active ? FontWeight.w700 : FontWeight.w500,
                    ).copyWith(
                      color: active ? MoColors.caramelDark : MoColors.inkSoft,
                    ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _LeadsExhaustedBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(MoSp.x4, MoSp.x3, MoSp.x4, 0),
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

class _ProductCard extends StatelessWidget {
  final Product product;
  final bool disabled;
  final VoidCallback onTap;

  const _ProductCard({
    required this.product,
    required this.onTap,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    final notAvailable = product.status == MoStatus.soldout || disabled;
    return Opacity(
      opacity: notAvailable ? 0.55 : 1,
      child: MoCard(
        padding: EdgeInsets.zero,
        onTap: notAvailable ? null : onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image takes whatever vertical space is left after the
            // text block claims its natural height. The text block
            // always fits — image just becomes shorter on narrow viewports.
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(MoR.md),
                ),
                child: MoProductImage(
                  url: product.imageUrl,
                  gradient: product.gradient,
                  size: double.infinity,
                  borderRadius: BorderRadius.zero,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(MoSp.x3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: MoType.ui(13, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  // Badge above the price avoids the cramped row on
                  // narrow cards. Default `available` doesn't get a badge —
                  // the absence is the signal.
                  if (product.status != MoStatus.available) ...[
                    MoStatusBadge(status: product.status),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    clp(product.price),
                    style: MoType.display(15, weight: FontWeight.w700),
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

class _CartCta extends ConsumerWidget {
  final int itemCount;
  final int total;
  final String slug;
  const _CartCta({
    required this.itemCount,
    required this.total,
    required this.slug,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(MoSp.x4),
        decoration: const BoxDecoration(
          color: MoColors.cream,
          border: Border(top: BorderSide(color: MoColors.border)),
        ),
        child: ElevatedButton(
          onPressed: () => CartSheet.open(context, slug: slug),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Ver carrito · $itemCount items'),
                Text(
                  clp(total),
                  style: MoType.display(
                    14,
                    weight: FontWeight.w700,
                  ).copyWith(color: MoColors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AboutTab extends StatelessWidget {
  final Store store;
  const _AboutTab({required this.store});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x4, MoSp.x4, MoSp.x4, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sobre', style: MoType.display(17, weight: FontWeight.w600)),
          const SizedBox(height: MoSp.x3),
          Text(
            store.bio,
            style: MoType.ui(
              13,
              weight: FontWeight.w400,
            ).copyWith(color: MoColors.inkSoft, height: 1.5),
          ),
          const SizedBox(height: MoSp.x5),
          _aboutSection(
            'Atención',
            'Días: ${store.openingDays.join(', ')}\nHorario de retiro: ${store.pickupHours}',
          ),
          const SizedBox(height: MoSp.x4),
          _aboutSection('Política', store.policy),
          const SizedBox(height: MoSp.x6),
          TextButton(onPressed: () {}, child: const Text('Reportar tienda')),
        ],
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
        Text(body, style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
      ],
    );
  }
}

class _StorefrontShimmer extends StatelessWidget {
  const _StorefrontShimmer();

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            color: MoColors.caramelSoft,
            padding: const EdgeInsets.fromLTRB(
              MoSp.x4,
              MoSp.x6,
              MoSp.x4,
              MoSp.x4,
            ),
            child: Row(
              children: [
                MoShimmer.circle(size: 48),
                const SizedBox(width: MoSp.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MoShimmer.line(width: 200, height: 18),
                      const SizedBox(height: MoSp.x2),
                      MoShimmer.line(width: 140, height: 11),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(MoSp.x4),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: MoSp.x3,
              mainAxisSpacing: MoSp.x3,
              childAspectRatio: 0.74,
            ),
            delegate: SliverChildBuilderDelegate(
              (_, _) => MoShimmer.productCard(),
              childCount: 4,
            ),
          ),
        ),
      ],
    );
  }
}
