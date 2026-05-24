import 'package:flutter/material.dart';

import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import 'desktop_kit.dart';

/// Desktop admin — "Cupones" screen (Entrega 5). A Pro feature.
///
/// Recreates the coupons view from the design source: a header with a
/// "+ Crear cupón" primary, a responsive [Wrap] of coupon cards styled like a
/// punched ticket (big mono code, large discount %, usage and expiry), and — at
/// the bottom — an upsell block reminding Tiendita owners that coupons live on
/// the Pro plan.
///
/// The surrounding [DesktopAdminShell] supplies the sidebar and the scrollable
/// work area; this widget is just the scrollable content.
class DesktopCuponesScreen extends StatelessWidget {
  const DesktopCuponesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
          DskDemoBanner(),
          _Header(),
          _CouponGrid(),
          _ProUpsell(),
          SizedBox(height: MoSp.x7),
        ],
      ),
    );
  }
}

// ─── Header ──────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x7, MoSp.x6, MoSp.x7, MoSp.x4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Cupones',
                    style: MoType.display(28, weight: FontWeight.w600)),
                const SizedBox(height: MoSp.x1),
                Text(
                  'Descuentos para fidelizar a tus vecinas.',
                  style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
                ),
              ],
            ),
          ),
          const SizedBox(width: MoSp.x4),
          DskButton.primary('+ Crear cupón',
              onPressed: () => dskSoon(context, 'Crear cupón — próximamente')),
        ],
      ),
    );
  }
}

// ─── Coupon grid ───────────────────────────────────────────────────────────

class _Coupon {
  final String code;
  final int percent;
  final int used;
  final int cap;
  final String expiry;
  final bool expired;
  const _Coupon(this.code, this.percent, this.used, this.cap, this.expiry,
      {this.expired = false});
}

const _coupons = <_Coupon>[
  _Coupon('VECINA10', 10, 34, 100, 'Vence 30 jun 2026'),
  _Coupon('PRIMERA15', 15, 12, 50, 'Vence 31 dic 2026'),
  _Coupon('NAVIDAD20', 20, 100, 100, 'Venció 25 dic 2025', expired: true),
];

class _CouponGrid extends StatelessWidget {
  const _CouponGrid();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x7, 0, MoSp.x7, MoSp.x6),
      child: Wrap(
        spacing: MoR.lg,
        runSpacing: MoR.lg,
        children: [
          for (final c in _coupons) _CouponCard(c),
        ],
      ),
    );
  }
}

class _CouponCard extends StatelessWidget {
  final _Coupon coupon;
  const _CouponCard(this.coupon);

  @override
  Widget build(BuildContext context) {
    final expired = coupon.expired;
    return SizedBox(
      width: 280,
      child: DskCard(
        padding: EdgeInsets.zero,
        color: expired ? MoColors.dangerBg : MoColors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ticket head: code + discount.
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const DskEyebrow('Código'),
                        const SizedBox(height: 4),
                        Text(
                          coupon.code,
                          style: MoType.mono(19, weight: FontWeight.w700)
                              .copyWith(
                            color: expired
                                ? MoColors.dangerInk
                                : MoColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: MoSp.x2),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${coupon.percent}%',
                        style: MoType.display(30, weight: FontWeight.w700)
                            .copyWith(
                          color: expired
                              ? MoColors.dangerInk
                              : MoColors.caramel,
                        ),
                      ),
                      Text(
                        'dcto.',
                        style: MoType.ui(11).copyWith(color: MoColors.inkMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Perforation line — the "punched ticket" divider.
            const _Perforation(),
            // Ticket foot: usage, expiry, status.
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Usos',
                          style: MoType.ui(11.5)
                              .copyWith(color: MoColors.inkMuted)),
                      Text(
                        '${coupon.used}/${coupon.cap}',
                        style: MoType.mono(12.5, weight: FontWeight.w700)
                            .copyWith(color: MoColors.inkSoft),
                      ),
                    ],
                  ),
                  const SizedBox(height: MoSp.x2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          coupon.expiry,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MoType.ui(11.5)
                              .copyWith(color: MoColors.inkMuted),
                        ),
                      ),
                      const SizedBox(width: MoSp.x2),
                      if (expired)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: MoColors.dangerBg,
                            border: Border.all(color: MoColors.dangerInk),
                            borderRadius: BorderRadius.circular(MoR.pill),
                          ),
                          child: Text(
                            'Vencido',
                            style: MoType.ui(11, weight: FontWeight.w700)
                                .copyWith(color: MoColors.dangerInk),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: MoColors.successBg,
                            borderRadius: BorderRadius.circular(MoR.pill),
                          ),
                          child: Text(
                            'Activo',
                            style: MoType.ui(11, weight: FontWeight.w700)
                                .copyWith(color: MoColors.successInk),
                          ),
                        ),
                    ],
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

/// A horizontal dashed line with notches at each end — the ticket perforation.
class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 12,
      child: Row(
        children: [
          _Notch(left: true),
          const Expanded(child: _DashedLine()),
          _Notch(left: false),
        ],
      ),
    );
  }
}

class _Notch extends StatelessWidget {
  final bool left;
  const _Notch({required this.left});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: kDeskBg,
        shape: BoxShape.circle,
        border: Border.all(color: MoColors.border),
      ),
      // Push half the notch off the card edge so it reads as a punch.
      transform: Matrix4.translationValues(left ? -6 : 6, 0, 0),
    );
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dash = 5.0;
        const gap = 4.0;
        final count = (constraints.maxWidth / (dash + gap)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(
              width: dash,
              height: 1,
              color: MoColors.border,
            ),
          ),
        );
      },
    );
  }
}

// ─── Pro upsell ─────────────────────────────────────────────────────────────

class _ProUpsell extends StatelessWidget {
  const _ProUpsell();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MoSp.x7),
      child: DskCard(
        color: MoColors.caramelSoft,
        padding: const EdgeInsets.all(MoSp.x6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const DskEyebrow('Plan Pro', color: MoColors.caramelDark),
                  const SizedBox(height: MoSp.x1),
                  Text(
                    'Los cupones son parte de Pro',
                    style: MoType.display(19, weight: FontWeight.w600)
                        .copyWith(color: MoColors.caramelDark),
                  ),
                  const SizedBox(height: MoSp.x1),
                  Text(
                    'Crea descuentos ilimitados, fija topes de uso y vencimientos '
                    'para premiar a tus mejores vecinas.',
                    style: MoType.ui(12.5).copyWith(color: MoColors.caramelDark),
                  ),
                ],
              ),
            ),
            const SizedBox(width: MoSp.x6),
            DskButton.primary('Subir a Pro',
                onPressed: () => dskSoon(context, 'Planes Pro — próximamente')),
          ],
        ),
      ),
    );
  }
}
