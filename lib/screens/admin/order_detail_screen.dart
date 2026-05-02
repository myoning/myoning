import 'package:flutter/material.dart';

import '../../data/models/order.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../util/clp.dart';
import '../../widgets/mo_avatar.dart';
import '../../widgets/mo_button.dart';
import '../../widgets/mo_card.dart';
import '../../widgets/mo_product_image.dart';

class OrderDetailScreen extends StatelessWidget {
  final Order order;
  const OrderDetailScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Pedido ${order.id.toUpperCase()}'),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              MoSp.x4, MoSp.x4, MoSp.x4, 120),
          children: [
            _StatusHero(status: order.status, placedAt: order.placedAt),
            const SizedBox(height: MoSp.x4),
            MoCard(
              padding: const EdgeInsets.all(MoSp.x4),
              child: Row(children: [
                MoAvatar(initials: order.customerInitials, size: MoAvatarSize.large),
                const SizedBox(width: MoSp.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.customerName,
                          style: MoType.ui(14, weight: FontWeight.w700)),
                      Text(order.customerApt,
                          style: MoType.ui(11)
                              .copyWith(color: MoColors.inkMuted)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.chat_bubble_outline),
                  color: MoColors.caramelDark,
                ),
              ]),
            ),
            const SizedBox(height: MoSp.x3),
            MoCard(
              padding: const EdgeInsets.all(MoSp.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PEDIDO',
                      style: MoType.ui(9, weight: FontWeight.w700)
                          .copyWith(
                              color: MoColors.inkMuted, letterSpacing: 1.2)),
                  const SizedBox(height: MoSp.x2),
                  ...order.lines.map((l) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(children: [
                          MoProductImage(
                            size: 40,
                            gradient: l.gradientHex
                                ?.map((h) => Color(h))
                                .toList(),
                          ),
                          const SizedBox(width: MoSp.x3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.variantName == null
                                      ? l.productName
                                      : '${l.productName} · ${l.variantName}',
                                  style: MoType.ui(13,
                                      weight: FontWeight.w600),
                                ),
                                Text('${l.qty} × ${clp(l.unitPrice)}',
                                    style: MoType.ui(11).copyWith(
                                        color: MoColors.inkMuted)),
                              ],
                            ),
                          ),
                          Text(clp(l.lineTotal),
                              style: MoType.ui(13,
                                  weight: FontWeight.w700)),
                        ]),
                      )),
                  const Divider(),
                  Row(children: [
                    Text('Total',
                        style: MoType.ui(13, weight: FontWeight.w700)),
                    const Spacer(),
                    Text(clp(order.total),
                        style: MoType.display(17, weight: FontWeight.w700)),
                  ]),
                ],
              ),
            ),
            if (order.note != null) ...[
              const SizedBox(height: MoSp.x3),
              Container(
                padding: const EdgeInsets.all(MoSp.x4),
                decoration: BoxDecoration(
                  color: MoColors.creamSoft,
                  borderRadius: BorderRadius.circular(MoR.md),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.format_quote,
                        size: 18, color: MoColors.inkMuted),
                    const SizedBox(width: MoSp.x2),
                    Expanded(
                      child: Text(order.note!,
                          style: MoType.ui(13)
                              .copyWith(
                                  fontStyle: FontStyle.italic,
                                  color: MoColors.inkSoft)),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: MoSp.x3),
            MoCard(
              padding: const EdgeInsets.all(MoSp.x4),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(MoSp.x3),
                  decoration: BoxDecoration(
                    color: MoColors.caramelSoft,
                    borderRadius: BorderRadius.circular(MoR.md),
                  ),
                  child: const Icon(Icons.calendar_today,
                      color: MoColors.caramelDark),
                ),
                const SizedBox(width: MoSp.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Retiro',
                          style: MoType.ui(11)
                              .copyWith(color: MoColors.inkMuted)),
                      Text(_fmtDate(order.pickupAt),
                          style: MoType.ui(13, weight: FontWeight.w700)),
                      Text(order.pickupHours,
                          style: MoType.ui(12)
                              .copyWith(color: MoColors.inkSoft)),
                    ],
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _StickyCta(status: order.status),
    );
  }

  String _fmtDate(DateTime d) {
    const days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    const months = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
    ];
    return '${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]}';
  }
}

class _StatusHero extends StatelessWidget {
  final OrderStatus status;
  final DateTime placedAt;
  const _StatusHero({required this.status, required this.placedAt});

  (Color, Color, String, String) _resolve() {
    switch (status) {
      case OrderStatus.pending:
        return (MoColors.warnBg, MoColors.warnInk, 'NUEVO', 'Necesita tu aceptación');
      case OrderStatus.inProgress:
        return (MoColors.caramelSoft, MoColors.caramelDark, 'EN PREPARACIÓN', 'Lo estás horneando');
      case OrderStatus.ready:
        return (MoColors.successBg, MoColors.successInk, 'LISTO PARA RETIRAR', 'El cliente puede pasar');
      case OrderStatus.done:
        return (MoColors.borderSoft, MoColors.inkMuted, 'ENTREGADO', 'Cerrado');
      case OrderStatus.cancelled:
        return (MoColors.dangerBg, MoColors.dangerInk, 'CANCELADO', 'El pedido se canceló');
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, ink, label, sub) = _resolve();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(MoSp.x4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: MoType.ui(9, weight: FontWeight.w700)
                  .copyWith(color: ink, letterSpacing: 1.2)),
          const SizedBox(height: 4),
          Text(sub,
              style:
                  MoType.display(19, weight: FontWeight.w600).copyWith(color: ink)),
        ],
      ),
    );
  }
}

class _StickyCta extends StatelessWidget {
  final OrderStatus status;
  const _StickyCta({required this.status});

  @override
  Widget build(BuildContext context) {
    final (primary, secondary) = switch (status) {
      OrderStatus.pending => ('Aceptar pedido', 'Cancelar'),
      OrderStatus.inProgress => ('Marcar listo', 'Cancelar'),
      OrderStatus.ready => ('Notificar comprador', 'Cancelar'),
      _ => (null, null),
    };
    if (primary == null) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(MoSp.x4, MoSp.x3, MoSp.x4, MoSp.x4),
        decoration: const BoxDecoration(
          color: MoColors.cream,
          border: Border(top: BorderSide(color: MoColors.border)),
        ),
        child: Row(children: [
          Expanded(
            child: MoButtonSecondary(
              label: secondary!,
              onPressed: () {},
              expand: true,
            ),
          ),
          const SizedBox(width: MoSp.x2),
          Expanded(
            flex: 2,
            child: MoButton(
              label: primary,
              expand: true,
              onPressed: () {},
            ),
          ),
        ]),
      ),
    );
  }
}
