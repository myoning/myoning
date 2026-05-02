import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock/mock_data.dart';
import '../../data/models/order.dart';
import '../../data/providers.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../util/clp.dart';
import '../../widgets/mo_avatar.dart';
import '../../widgets/mo_card.dart';
import '../../widgets/mo_kpi.dart';
import '../../widgets/mo_shimmer.dart';
import '../../widgets/mo_status_badge.dart';
import 'order_detail_screen.dart';

class OrdersHomeScreen extends ConsumerWidget {
  const OrdersHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersSnap = ref.watch(ordersProvider);
    final cartsSnap = ref.watch(openCartsProvider);

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(ordersProvider);
          ref.invalidate(openCartsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              MoSp.x4, MoSp.x4, MoSp.x4, MoSp.x6),
          children: [
            _Header(),
            const SizedBox(height: MoSp.x4),
            Text('Hola Vero, esta semana hornea:',
                style: MoType.display(22, weight: FontWeight.w600)),
            const SizedBox(height: MoSp.x4),
            Row(children: [
              Expanded(
                child: MoKpi(label: 'Pedidos', value: '7', delta: '+18%'),
              ),
              const SizedBox(width: MoSp.x2),
              Expanded(
                child:
                    MoKpi(label: 'Ventas', value: clp(248000), delta: '+22%'),
              ),
              const SizedBox(width: MoSp.x2),
              Expanded(
                child: MoKpi(label: 'Visitas', value: '184', delta: '+9%'),
              ),
            ]),
            const SizedBox(height: MoSp.x5),
            Text('Pedidos pendientes',
                style: MoType.display(17, weight: FontWeight.w600)),
            const SizedBox(height: MoSp.x3),
            ordersSnap.when(
              loading: () => Column(
                children: List.generate(
                  3,
                  (_) => Padding(
                    padding: const EdgeInsets.only(bottom: MoSp.x2),
                    child: MoShimmer.orderCard(),
                  ),
                ),
              ),
              error: (e, _) => Text('Error: $e'),
              data: (snap) => Column(
                children: snap.data
                    .map((o) => Padding(
                          padding: const EdgeInsets.only(bottom: MoSp.x2),
                          child: _OrderCard(order: o),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: MoSp.x4),
            // F1 — Carritos abiertos
            cartsSnap.when(
              loading: () => MoShimmer.orderCard(),
              error: (e, _) => const SizedBox.shrink(),
              data: (snap) => _OpenCartsTile(carts: snap.data),
            ),
            const SizedBox(height: MoSp.x5),
            Text('Resumen de la semana',
                style: MoType.display(17, weight: FontWeight.w600)),
            const SizedBox(height: MoSp.x3),
            MoCard(
              padding: const EdgeInsets.all(MoSp.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  _SummaryRow(emoji: '🍰', label: '4 tortas tres leches'),
                  _SummaryRow(emoji: '🥧', label: '6 lemon pies'),
                  _SummaryRow(emoji: '🍪', label: '9 packs de galletas'),
                  _SummaryRow(emoji: '🟫', label: '3 brownies con nuez'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      MoAvatar(initials: 'VG', size: MoAvatarSize.medium),
      const SizedBox(width: MoSp.x3),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(MockData.vero.name,
                style: MoType.ui(13, weight: FontWeight.w700)),
            Text('${MockData.vero.leadsUsed}/${MockData.vero.leadsCap} leads usados',
                style: MoType.ui(11)
                    .copyWith(color: MoColors.inkMuted)),
          ],
        ),
      ),
      IconButton(
        onPressed: () {},
        icon: const Icon(Icons.notifications_outlined),
        color: MoColors.inkSoft,
      ),
    ]);
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  const _OrderCard({required this.order});

  bool get _isNew => order.status == OrderStatus.pending;

  @override
  Widget build(BuildContext context) {
    return MoCard(
      padding: const EdgeInsets.all(MoSp.x3),
      borderColor: _isNew ? MoColors.caramel : MoColors.border,
      background:
          _isNew ? MoColors.caramelSoft.withValues(alpha: 0.25) : MoColors.white,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OrderDetailScreen(order: order)),
      ),
      child: Row(children: [
        MoAvatar(initials: order.customerInitials, size: MoAvatarSize.medium),
        const SizedBox(width: MoSp.x3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text(order.customerName,
                      style: MoType.ui(13, weight: FontWeight.w700)),
                ),
                _statusBadge(),
              ]),
              const SizedBox(height: 2),
              Text(
                '${order.customerApt} · ${order.lines.fold(0, (a, b) => a + b.qty)} items',
                style:
                    MoType.ui(11).copyWith(color: MoColors.inkMuted),
              ),
              const SizedBox(height: 4),
              Text(clp(order.total),
                  style: MoType.display(14, weight: FontWeight.w700)),
            ],
          ),
        ),
        const Icon(Icons.chevron_right, color: MoColors.inkMuted),
      ]),
    );
  }

  Widget _statusBadge() {
    return switch (order.status) {
      OrderStatus.pending => const MoStatusBadge(
          status: MoStatus.lowstock, label: 'NUEVO'),
      OrderStatus.inProgress => const MoStatusBadge(
          status: MoStatus.oncommission, label: 'EN PREP'),
      OrderStatus.ready => const MoStatusBadge(
          status: MoStatus.available, label: 'LISTO'),
      OrderStatus.done => const MoStatusBadge(
          status: MoStatus.hidden, label: 'ENTREGADO'),
      OrderStatus.cancelled => const MoStatusBadge(
          status: MoStatus.paused, label: 'CANCELADO'),
    };
  }
}

class _OpenCartsTile extends StatefulWidget {
  final List<OpenCart> carts;
  const _OpenCartsTile({required this.carts});

  @override
  State<_OpenCartsTile> createState() => _OpenCartsTileState();
}

class _OpenCartsTileState extends State<_OpenCartsTile> {
  bool expanded = false;

  String _agoLabel(Duration d) {
    if (d.inMinutes < 60) return 'hace ${d.inMinutes} min';
    if (d.inHours < 24) return 'hace ${d.inHours}h';
    return 'hace ${d.inDays}d';
  }

  @override
  Widget build(BuildContext context) {
    return MoCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(MoR.md),
            onTap: () => setState(() => expanded = !expanded),
            child: Padding(
              padding: const EdgeInsets.all(MoSp.x3),
              child: Row(children: [
                Icon(expanded ? Icons.expand_less : Icons.expand_more,
                    color: MoColors.inkSoft),
                const SizedBox(width: MoSp.x2),
                Text('Carritos abiertos',
                    style: MoType.ui(13, weight: FontWeight.w600)),
                const SizedBox(width: MoSp.x2),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: MoColors.creamSoft,
                    borderRadius: BorderRadius.circular(MoR.pill),
                  ),
                  child: Text('${widget.carts.length}',
                      style: MoType.ui(10, weight: FontWeight.w700)
                          .copyWith(color: MoColors.inkSoft)),
                ),
                const Spacer(),
                Text('${widget.carts.length} personas',
                    style: MoType.ui(11)
                        .copyWith(color: MoColors.inkMuted)),
              ]),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 0),
            ...widget.carts.map((c) => Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: MoSp.x3, vertical: MoSp.x2),
                  child: Row(children: [
                    MoAvatar(
                      initials:
                          c.anonymous ? '?' : c.displayName[0].toUpperCase(),
                      size: MoAvatarSize.small,
                    ),
                    const SizedBox(width: MoSp.x2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.anonymous ? 'Visitante anónimo' : c.displayName,
                            style: MoType.ui(12, weight: FontWeight.w600),
                          ),
                          Text(
                            '${c.itemCount} items · ${clp(c.subtotal)} · ${_agoLabel(c.since)}',
                            style: MoType.ui(11)
                                .copyWith(color: MoColors.inkMuted),
                          ),
                        ],
                      ),
                    ),
                  ]),
                )),
            const SizedBox(height: MoSp.x2),
          ],
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String emoji;
  final String label;
  const _SummaryRow({required this.emoji, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: MoSp.x3),
        Text(label, style: MoType.ui(13)),
      ]),
    );
  }
}
