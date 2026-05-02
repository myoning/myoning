import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../services/owner_api.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/mo_avatar.dart';
import '../../widgets/mo_card.dart';
import '../../widgets/mo_shimmer.dart';
import '../../widgets/mo_stars.dart';

class InboxScreen extends ConsumerWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(ownerDashboardProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Reseñas')),
      body: SafeArea(
        child: dashboardAsync.when(
          loading: _shimmer,
          error: (e, _) => _err(),
          data: (dashboard) {
            if (dashboard == null || !dashboard.hasStore) {
              return _emptyNoStore();
            }
            final reviewsAsync =
                ref.watch(reviewsProvider(dashboard.firstStore!.slug));
            return reviewsAsync.when(
              loading: _shimmer,
              error: (e, _) => _err(),
              data: (snap) {
                if (snap.data.isEmpty) {
                  return _emptyNoReviews();
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(MoSp.x4),
                  itemCount: snap.data.length,
                  separatorBuilder: (_, _) => const SizedBox(height: MoSp.x3),
                  itemBuilder: (ctx, i) {
                    final r = snap.data[i];
                    return MoCard(
                      padding: const EdgeInsets.all(MoSp.x4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            MoAvatar(
                                initials: r.authorInitials,
                                size: MoAvatarSize.small),
                            const SizedBox(width: MoSp.x2),
                            Expanded(
                              child: Text(r.authorName,
                                  style: MoType.ui(13,
                                      weight: FontWeight.w600)),
                            ),
                            MoStars(rating: r.rating.toDouble()),
                          ]),
                          const SizedBox(height: MoSp.x3),
                          Text(r.text,
                              style: MoType.ui(13)
                                  .copyWith(color: MoColors.inkSoft)),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _shimmer() => ListView(
        padding: const EdgeInsets.all(MoSp.x4),
        children: List.generate(
            3,
            (_) => Padding(
                padding: const EdgeInsets.only(bottom: MoSp.x2),
                child: MoShimmer.orderCard())),
      );

  Widget _err() => Center(
        child: Text('No pudimos cargar tus reseñas',
            style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
      );

  Widget _emptyNoStore() => Center(
        child: Padding(
          padding: const EdgeInsets.all(MoSp.x6),
          child: Text('Crea tu tienda para empezar a recibir reseñas.',
              textAlign: TextAlign.center,
              style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
        ),
      );

  Widget _emptyNoReviews() => Center(
        child: Padding(
          padding: const EdgeInsets.all(MoSp.x6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.chat_bubble_outline,
                  size: 36, color: MoColors.inkMuted),
              const SizedBox(height: MoSp.x3),
              Text('Aún no hay reseñas',
                  style: MoType.display(17, weight: FontWeight.w600)),
              const SizedBox(height: MoSp.x2),
              Text(
                'Cuando un cliente deje una reseña va a aparecer aquí.',
                textAlign: TextAlign.center,
                style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
              ),
            ],
          ),
        ),
      );
}
