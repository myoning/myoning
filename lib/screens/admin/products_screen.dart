import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock/mock_data.dart';
import '../../data/providers.dart';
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
    final productsSnap = ref.watch(productsProvider(MockData.vero.slug));
    return Scaffold(
      backgroundColor: MoColors.cream,
      appBar: AppBar(
        title: const Text('Productos'),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.search)),
        ],
      ),
      body: SafeArea(
        child: productsSnap.when(
          loading: () => ListView(
            padding: const EdgeInsets.all(MoSp.x4),
            children: List.generate(
              4,
              (_) => Padding(
                padding: const EdgeInsets.only(bottom: MoSp.x2),
                child: MoShimmer.orderCard(),
              ),
            ),
          ),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (snap) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(productsProvider);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(MoSp.x4),
              itemCount: snap.data.length,
              separatorBuilder: (_, _) => const SizedBox(height: MoSp.x2),
              itemBuilder: (ctx, i) {
                final p = snap.data[i];
                return MoCard(
                  padding: const EdgeInsets.all(MoSp.x3),
                  onTap: () {},
                  child: Row(children: [
                    MoProductImage(
                        gradient: p.gradient, url: p.imageUrl, size: 56),
                    const SizedBox(width: MoSp.x3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name,
                              style: MoType.ui(13, weight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Row(children: [
                            Text(clp(p.price),
                                style: MoType.ui(12,
                                    weight: FontWeight.w700)),
                            const SizedBox(width: MoSp.x2),
                            if (p.hasVariants)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: MoColors.creamSoft,
                                  borderRadius:
                                      BorderRadius.circular(MoR.pill),
                                ),
                                child: Text(
                                    '${p.variants.length} variantes',
                                    style: MoType.ui(9,
                                            weight: FontWeight.w700)
                                        .copyWith(
                                            color: MoColors.inkSoft,
                                            letterSpacing: 0.5)),
                              ),
                          ]),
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
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: MoColors.caramel,
        foregroundColor: MoColors.white,
        onPressed: () {},
        child: const Icon(Icons.add),
      ),
    );
  }
}
