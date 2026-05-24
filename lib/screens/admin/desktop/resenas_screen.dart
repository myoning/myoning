import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/owned_store.dart';
import '../../../data/models/review.dart';
import '../../../data/providers.dart';
import '../../../services/owner_api.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import 'desktop_kit.dart';

/// Reseñas (Entrega 5, desktop admin). Header + rating filter pills, then a
/// vertical list of review cards. Unanswered reviews carry a SIN RESPONDER
/// badge and an inline reply field; answered reviews show the owner's reply in
/// a creamSoft sub-box. All copy es-CL.
///
/// Reads the owner's first store from [ownerDashboardProvider], then the real
/// reviews from [reviewsProvider] keyed by the store slug. Replying isn't wired
/// yet (no reply endpoint) — the button shows [dskSoon].
class DesktopResenasScreen extends ConsumerWidget {
  const DesktopResenasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dash = ref.watch(ownerDashboardProvider);
    return dash.when(
      loading: () => const _Centered(child: CircularProgressIndicator()),
      error: (_, _) => const DskNoStore(),
      data: (d) {
        final store = d?.firstStore;
        if (store == null) return const DskNoStore();
        return _ResenasBody(store: store);
      },
    );
  }
}

class _ResenasBody extends ConsumerWidget {
  final OwnedStore store;
  const _ResenasBody({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(reviewsProvider(store.slug));
    return reviewsAsync.when(
      loading: () => const _Centered(child: CircularProgressIndicator()),
      error: (_, _) => const _Centered(
        child: Text('No pudimos cargar tus reseñas. Intenta de nuevo.'),
      ),
      data: (snapshot) {
        final reviews = snapshot.data;
        final avg = reviews.isEmpty
            ? 0.0
            : reviews.map((r) => r.rating).reduce((a, b) => a + b) /
                reviews.length;
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(average: avg, count: reviews.length),
              const _FilterRow(),
              const SizedBox(height: MoSp.x5),
              Padding(
                padding: kDeskPadX,
                child: reviews.isEmpty
                    ? const _EmptyReviews()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < reviews.length; i++) ...[
                            _ReviewCard(review: reviews[i]),
                            if (i != reviews.length - 1)
                              const SizedBox(height: MoSp.x4),
                          ],
                          const SizedBox(height: MoSp.x7),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final double average;
  final int count;
  const _Header({required this.average, required this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x7, MoSp.x6, MoSp.x7, MoSp.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Reseñas', style: MoType.display(28, weight: FontWeight.w600)),
          const SizedBox(height: MoSp.x1),
          Row(
            children: [
              Text(count == 0 ? '—' : average.toStringAsFixed(1),
                  style: MoType.ui(13, weight: FontWeight.w700)
                      .copyWith(color: MoColors.ink)),
              const SizedBox(width: 3),
              const Text('★',
                  style: TextStyle(fontSize: 13, color: MoColors.starGold)),
              const SizedBox(width: 6),
              Text('· $count ${count == 1 ? 'reseña' : 'reseñas'}',
                  style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow();

  static const _filters = ['Todas', '5★', '4★', '3★', 'Sin responder'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: kDeskPadX,
      child: Wrap(
        spacing: MoSp.x2,
        runSpacing: MoSp.x2,
        children: [
          for (final f in _filters)
            DskPill(f,
                active: f == 'Todas',
                onTap: () => dskSoon(context, 'Filtrar "$f" — próximamente')),
        ],
      ),
    );
  }
}

// ── Review card ───────────────────────────────────────────────────────────────

class _ReviewCard extends StatelessWidget {
  final Review review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    return DskCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: avatar + name/date + stars.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Avatar(initials: review.authorInitials),
              const SizedBox(width: MoSp.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(review.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: MoType.ui(13.5, weight: FontWeight.w600)),
                        ),
                        if (!review.isAnswered) ...[
                          const SizedBox(width: MoSp.x2),
                          const _UnansweredBadge(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(_relativeDate(review.placedAt),
                        style:
                            MoType.ui(11.5).copyWith(color: MoColors.inkMuted)),
                  ],
                ),
              ),
              _Stars(count: review.rating),
            ],
          ),
          const SizedBox(height: MoSp.x3),
          if (review.productName.isNotEmpty) ...[
            _ProductChip(label: review.productName),
            const SizedBox(height: MoSp.x3),
          ],
          _ReviewText(text: review.text),
          if (review.isAnswered)
            _ReplyBox(reply: review.reply ?? '')
          else
            _ReplyComposer(authorName: review.authorName),
        ],
      ),
    );
  }
}

/// Short es-CL relative-time label for a review timestamp.
String _relativeDate(DateTime when) {
  final diff = DateTime.now().difference(when);
  if (diff.inMinutes < 1) return 'Recién';
  if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
  if (diff.inHours < 24) {
    final h = diff.inHours;
    return 'Hace $h ${h == 1 ? 'hora' : 'horas'}';
  }
  if (diff.inDays == 1) return 'Ayer';
  if (diff.inDays < 7) return 'Hace ${diff.inDays} días';
  final weeks = (diff.inDays / 7).floor();
  if (weeks < 5) return 'Hace $weeks ${weeks == 1 ? 'semana' : 'semanas'}';
  final months = (diff.inDays / 30).floor();
  return 'Hace $months ${months == 1 ? 'mes' : 'meses'}';
}

class _Avatar extends StatelessWidget {
  final String initials;
  const _Avatar({required this.initials});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: MoColors.caramelSoft,
        shape: BoxShape.circle,
      ),
      child: Text(initials,
          style: MoType.display(14, weight: FontWeight.w700)
              .copyWith(color: MoColors.caramelDark)),
    );
  }
}

class _Stars extends StatelessWidget {
  final int count;
  const _Stars({required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Text(i < count ? '★' : '☆',
              style: TextStyle(
                fontSize: 15,
                color: i < count ? MoColors.starGold : MoColors.border,
              )),
      ],
    );
  }
}

class _UnansweredBadge extends StatelessWidget {
  const _UnansweredBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: MoColors.warnBg,
        borderRadius: BorderRadius.circular(MoR.pill),
      ),
      child: Text('SIN RESPONDER',
          style: MoType.ui(9.5, weight: FontWeight.w700)
              .copyWith(color: MoColors.warnInk, letterSpacing: 0.8)),
    );
  }
}

class _ProductChip extends StatelessWidget {
  final String label;
  const _ProductChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: MoColors.creamSoft,
        borderRadius: BorderRadius.circular(MoR.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cake_outlined, size: 13, color: MoColors.caramelDark),
          const SizedBox(width: 5),
          Text(label,
              style: MoType.ui(11.5, weight: FontWeight.w600)
                  .copyWith(color: MoColors.inkSoft)),
        ],
      ),
    );
  }
}

/// Review body. Long reviews clamp to a few lines with a static "Ver más".
class _ReviewText extends StatelessWidget {
  final String text;
  const _ReviewText({required this.text});

  static const _clampThreshold = 320;

  @override
  Widget build(BuildContext context) {
    final long = text.length > _clampThreshold;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          maxLines: long ? 4 : null,
          overflow: long ? TextOverflow.ellipsis : TextOverflow.clip,
          style: MoType.ui(13)
              .copyWith(color: MoColors.inkSoft, height: 1.5),
        ),
        if (long) ...[
          const SizedBox(height: MoSp.x1),
          InkWell(
            onTap: () => dskSoon(context, 'Ver reseña completa — próximamente'),
            child: Text('Ver más',
                style: MoType.ui(12, weight: FontWeight.w600)
                    .copyWith(color: MoColors.caramel)),
          ),
        ],
      ],
    );
  }
}

/// Read-only display of the owner's existing reply (answered reviews).
class _ReplyBox extends StatelessWidget {
  final String reply;
  const _ReplyBox({required this.reply});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: MoSp.x4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MoColors.creamSoft,
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storefront_outlined,
                  size: 14, color: MoColors.caramelDark),
              const SizedBox(width: 6),
              Text('Tu respuesta',
                  style: MoType.ui(11, weight: FontWeight.w700)
                      .copyWith(color: MoColors.caramelDark, letterSpacing: 0.4)),
            ],
          ),
          const SizedBox(height: MoSp.x2),
          Text(reply,
              style: MoType.ui(12.5)
                  .copyWith(color: MoColors.inkSoft, height: 1.5)),
        ],
      ),
    );
  }
}

/// Inline reply field shown under an unanswered review. Sending isn't wired yet
/// (no reply endpoint) so "Responder" surfaces [dskSoon].
class _ReplyComposer extends StatelessWidget {
  final String authorName;
  const _ReplyComposer({required this.authorName});

  @override
  Widget build(BuildContext context) {
    final firstName = authorName.split(' ').first;
    return Padding(
      padding: const EdgeInsets.only(top: MoSp.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              color: MoColors.cream,
              border: Border.all(color: MoColors.border),
              borderRadius: BorderRadius.circular(MoR.md),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: TextField(
              minLines: 2,
              maxLines: 5,
              style: MoType.ui(12.5).copyWith(color: MoColors.ink),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Responder a $firstName…',
                hintStyle:
                    MoType.ui(12.5).copyWith(color: MoColors.inkMuted),
              ),
            ),
          ),
          const SizedBox(height: MoSp.x3),
          Align(
            alignment: Alignment.centerRight,
            child: DskButton.primary('Responder',
                onPressed: () => dskSoon(context, 'Enviar respuesta — próximamente')),
          ),
        ],
      ),
    );
  }
}

// ── Loading / empty states ──────────────────────────────────────────────────

class _Centered extends StatelessWidget {
  final Widget child;
  const _Centered({required this.child});

  @override
  Widget build(BuildContext context) => Center(child: child);
}

/// Shown when the catalog loaded but the store has no reviews yet.
class _EmptyReviews extends StatelessWidget {
  const _EmptyReviews();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MoSp.x9),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_outline, size: 40, color: MoColors.inkMuted),
          const SizedBox(height: MoSp.x3),
          Text('Aún no tienes reseñas',
              style: MoType.display(18, weight: FontWeight.w600)),
          const SizedBox(height: MoSp.x1),
          Text('Cuando tus vecinas valoren un pedido, lo verás acá.',
              textAlign: TextAlign.center,
              style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
        ],
      ),
    );
  }
}
