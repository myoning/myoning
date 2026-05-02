import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock/mock_data.dart';
import '../../data/models/review.dart';
import '../../data/providers.dart';
import '../../data/repositories/cache_policy.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/mo_avatar.dart';
import '../../widgets/mo_button.dart';
import '../../widgets/mo_card.dart';
import '../../widgets/mo_shimmer.dart';
import '../../widgets/mo_stars.dart';
import '../../widgets/mo_status_badge.dart';

class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final reviewsSnap = ref.watch(reviewsProvider(MockData.vero.slug));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inbox'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: MoSp.x4, vertical: MoSp.x2),
            child: Row(
              children: [
                _tabPill('Reseñas', 0),
                const SizedBox(width: MoSp.x2),
                _tabPill('Notificaciones', 1),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: tab == 0 ? _reviewsTab(reviewsSnap) : _notifsTab(),
      ),
    );
  }

  Widget _tabPill(String label, int i) {
    final active = i == tab;
    return GestureDetector(
      onTap: () => setState(() => tab = i),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: MoSp.x3, vertical: MoSp.x2),
        decoration: BoxDecoration(
          color: active ? MoColors.caramelSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(MoR.pill),
        ),
        child: Text(label,
            style: MoType.ui(12,
                    weight: active ? FontWeight.w700 : FontWeight.w500)
                .copyWith(
              color: active ? MoColors.caramelDark : MoColors.inkSoft,
            )),
      ),
    );
  }

  Widget _reviewsTab(AsyncValue<CachedSnapshot<List<Review>>> reviewsSnap) {
    return reviewsSnap.when(
      loading: () => ListView(
        padding: const EdgeInsets.all(MoSp.x4),
        children: List.generate(
            3,
            (_) => Padding(
                padding: const EdgeInsets.only(bottom: MoSp.x2),
                child: MoShimmer.orderCard())),
      ),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (snap) => ListView.separated(
        padding: const EdgeInsets.all(MoSp.x4),
        itemCount: snap.data.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: MoSp.x3),
        itemBuilder: (ctx, i) {
          if (i == 0) {
            return _summary(snap.data);
          }
          final r = snap.data[i - 1];
          return MoCard(
            padding: const EdgeInsets.all(MoSp.x4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  MoAvatar(
                      initials: r.authorInitials, size: MoAvatarSize.small),
                  const SizedBox(width: MoSp.x2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.authorName,
                            style: MoType.ui(13, weight: FontWeight.w600)),
                        Text(r.productName,
                            style: MoType.ui(11)
                                .copyWith(color: MoColors.inkMuted)),
                      ],
                    ),
                  ),
                  MoStars(rating: r.rating.toDouble()),
                ]),
                const SizedBox(height: MoSp.x3),
                Text(r.text,
                    style: MoType.ui(13)
                        .copyWith(color: MoColors.inkSoft)),
                if (r.isAnswered) ...[
                  const SizedBox(height: MoSp.x3),
                  Container(
                    padding: const EdgeInsets.all(MoSp.x3),
                    decoration: BoxDecoration(
                      color: MoColors.creamSoft,
                      borderRadius: BorderRadius.circular(MoR.sm),
                    ),
                    child: Text(r.reply!,
                        style: MoType.ui(12).copyWith(
                            color: MoColors.inkSoft,
                            fontStyle: FontStyle.italic)),
                  ),
                ] else ...[
                  const SizedBox(height: MoSp.x3),
                  Row(children: [
                    const MoStatusBadge(
                        status: MoStatus.lowstock, label: 'SIN RESPONDER'),
                    const Spacer(),
                    MoButtonSecondary(
                      label: 'Marcar vista',
                      onPressed: () {},
                    ),
                    const SizedBox(width: MoSp.x2),
                    MoButton(label: 'Responder', onPressed: () {}),
                  ]),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _summary(List<Review> reviews) {
    final avg = reviews.isEmpty
        ? 0.0
        : reviews.fold<int>(0, (a, b) => a + b.rating) / reviews.length;
    return MoCard(
      padding: const EdgeInsets.all(MoSp.x4),
      child: Row(children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('PROMEDIO',
                style: MoType.ui(9, weight: FontWeight.w700).copyWith(
                    color: MoColors.inkMuted, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            Text(avg.toStringAsFixed(1),
                style: MoType.display(28, weight: FontWeight.w700)),
            MoStars(rating: avg),
          ],
        ),
        const Spacer(),
        Text('${reviews.length} reseñas',
            style: MoType.ui(12).copyWith(color: MoColors.inkSoft)),
      ]),
    );
  }

  Widget _notifsTab() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MoSp.x6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.notifications_none,
                size: 36, color: MoColors.inkMuted),
            const SizedBox(height: MoSp.x3),
            Text('Sin notificaciones nuevas',
                style: MoType.display(17, weight: FontWeight.w600)),
            const SizedBox(height: MoSp.x2),
            Text('Cuando alguien te escriba o pase algo importante, va a aparecer aquí.',
                textAlign: TextAlign.center,
                style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
          ],
        ),
      ),
    );
  }
}
