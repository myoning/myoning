import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/owner_api.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../util/clp.dart';
import '../../widgets/mo_card.dart';
import '../../widgets/mo_product_image.dart';
import '../../widgets/mo_shimmer.dart';
import '../../widgets/mo_status_badge.dart';

class ProductsScreen extends ConsumerWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(ownerDashboardProvider);
    return Scaffold(
      backgroundColor: MoColors.cream,
      appBar: AppBar(
        title: const Text('Productos'),
      ),
      body: SafeArea(
        child: dashboardAsync.when(
          loading: () => _shimmer(),
          error: (e, _) => _error(context, ref),
          data: (dashboard) {
            if (dashboard == null || !dashboard.hasStore) {
              return _NoStoreYet();
            }
            final store = dashboard.firstStore!;
            final productsAsync = ref.watch(ownerProductsProvider(store.id));
            return productsAsync.when(
              loading: () => _shimmer(),
              error: (e, _) => _error(context, ref),
              data: (products) {
                if (products.isEmpty) {
                  return _EmptyProducts();
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(ownerProductsProvider(store.id));
                    await ref.read(ownerProductsProvider(store.id).future);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.all(MoSp.x4),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(height: MoSp.x2),
                    itemBuilder: (ctx, i) {
                      final p = products[i];
                      return MoCard(
                        padding: const EdgeInsets.all(MoSp.x3),
                        onTap: () {},
                        child: Row(children: [
                          MoProductImage(
                            gradient: p.gradient,
                            url: p.imageUrl,
                            size: 56,
                          ),
                          const SizedBox(width: MoSp.x3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name,
                                    style: MoType.ui(13,
                                        weight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text(clp(p.price),
                                    style: MoType.ui(12,
                                        weight: FontWeight.w700)),
                              ],
                            ),
                          ),
                          const SizedBox(width: MoSp.x2),
                          MoStatusBadge(status: p.status),
                          const SizedBox(width: MoSp.x2),
                          const Icon(Icons.chevron_right,
                              color: MoColors.inkMuted),
                        ]),
                      );
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: dashboardAsync.maybeWhen(
        data: (d) => d != null && d.hasStore,
        orElse: () => false,
      )
          ? FloatingActionButton(
              backgroundColor: MoColors.caramel,
              foregroundColor: MoColors.white,
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Editor de productos llega en la próxima entrega.'),
                ),
              ),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _shimmer() {
    return ListView(
      padding: const EdgeInsets.all(MoSp.x4),
      children: List.generate(
        4,
        (_) => Padding(
          padding: const EdgeInsets.only(bottom: MoSp.x2),
          child: MoShimmer.orderCard(),
        ),
      ),
    );
  }

  Widget _error(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MoSp.x6),
        child: Text(
          'No pudimos cargar tus productos. Reintenta en un momento.',
          textAlign: TextAlign.center,
          style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
        ),
      ),
    );
  }
}

class _NoStoreYet extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MoSp.x6),
        child: Text('Crea tu tienda para agregar productos.',
            textAlign: TextAlign.center,
            style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
      ),
    );
  }
}

class _EmptyProducts extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MoSp.x6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inventory_2_outlined,
                size: 36, color: MoColors.inkMuted),
            const SizedBox(height: MoSp.x3),
            Text('Tu catálogo está vacío',
                style: MoType.display(17, weight: FontWeight.w600)),
            const SizedBox(height: MoSp.x2),
            Text(
              'Agrega tu primer producto. El editor llega en la próxima entrega — por ahora puedes verlos aparecer cuando los crees al onboarding.',
              textAlign: TextAlign.center,
              style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}
