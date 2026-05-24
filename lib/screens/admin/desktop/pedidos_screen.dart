import 'package:flutter/material.dart';

import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../../../util/clp.dart';
import 'desktop_kit.dart';

/// Desktop admin home — the "Pedidos" landing screen (Entrega 5).
///
/// Recreates `DesktopAdminHome` from the design source: greeting header, a
/// 4-KPI strip, then a two-column area with the recent-orders table on the
/// left and an activity rail (urgent action, top products, latest review) on
/// the right. The surrounding [DesktopAdminShell] supplies the sidebar and the
/// scrollable work area; this widget is just the scrollable content.
class DesktopPedidosScreen extends StatelessWidget {
  const DesktopPedidosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
          DskDemoBanner(),
          _Header(),
          _KpiStrip(),
          _TwoColumnArea(),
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
                const DskEyebrow('Buenos días, Vero'),
                const SizedBox(height: MoSp.x1),
                Text('Tienes 3 pedidos por revisar',
                    style: MoType.display(32, weight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(width: MoSp.x4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DskButton.ghost('Exportar semana',
                  onPressed: () => dskSoon(context, 'Exportar semana — próximamente')),
              const SizedBox(width: MoR.md),
              DskButton.primary('+ Nuevo pedido manual',
                  onPressed: () =>
                      dskSoon(context, 'Pronto vas a poder cargar pedidos a mano acá')),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── KPI strip ───────────────────────────────────────────────────────────

class _Kpi {
  final String value;
  final String label;
  final String delta;
  final Color deltaColor;
  const _Kpi(this.value, this.label, this.delta, {this.deltaColor = MoColors.caramel});
}

class _KpiStrip extends StatelessWidget {
  const _KpiStrip();

  static const _kpis = <_Kpi>[
    _Kpi('\$248.500', 'Vendido esta semana', '+18%'),
    _Kpi('12', 'Pedidos completados', '+2 vs sem. pasada'),
    _Kpi('3', 'Por confirmar', 'urgente', deltaColor: MoColors.dangerInk),
    _Kpi('4.9 ★', 'Rating promedio', '148 reseñas'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x7, 0, MoSp.x7, MoSp.x6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < _kpis.length; i++) ...[
            if (i > 0) const SizedBox(width: MoR.lg),
            Expanded(child: _KpiCard(_kpis[i])),
          ],
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final _Kpi kpi;
  const _KpiCard(this.kpi);

  @override
  Widget build(BuildContext context) {
    return DskCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(kpi.label,
              style: MoType.ui(11, weight: FontWeight.w600)
                  .copyWith(color: MoColors.inkMuted)),
          const SizedBox(height: 6),
          Text(kpi.value, style: MoType.display(26, weight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(kpi.delta,
              style: MoType.ui(11, weight: FontWeight.w600)
                  .copyWith(color: kpi.deltaColor)),
        ],
      ),
    );
  }
}

// ─── Two-column area ───────────────────────────────────────────────────────

class _TwoColumnArea extends StatelessWidget {
  const _TwoColumnArea();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x7, 0, MoSp.x7, MoSp.x7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Expanded(flex: 16, child: _OrdersCard()),
          SizedBox(width: MoSp.x5),
          Expanded(flex: 10, child: _ActivityRail()),
        ],
      ),
    );
  }
}

// ─── Orders table ──────────────────────────────────────────────────────────

class _Order {
  final String n;
  final String name;
  final String initial;
  final String prod;
  final String when;
  final int total;
  final String status;
  final Color stBg;
  final Color stInk;
  const _Order(this.n, this.name, this.initial, this.prod, this.when,
      this.total, this.status, this.stBg, this.stInk);
}

const _orders = <_Order>[
  _Order('#0148', 'Camila R.', 'C', 'Tres leches + 2 lemon pie', 'Hace 14 min',
      48000, 'Por confirmar', MoColors.warnBg, MoColors.warnInk),
  _Order('#0147', 'Felipe S.', 'F', 'Red velvet · sin gluten', 'Hoy 09:22',
      22000, 'Por confirmar', MoColors.warnBg, MoColors.warnInk),
  _Order('#0146', 'Antonia L.', 'A', 'Brownie nuez · ×2', 'Ayer 18:40', 24000,
      'Por confirmar', MoColors.warnBg, MoColors.warnInk),
  _Order('#0145', 'Diego M.', 'D', 'Cheesecake', 'Ayer 14:10', 22000,
      'Preparando', MoColors.caramelSoft, MoColors.caramelDark),
  _Order('#0144', 'Sofía P.', 'S', 'Galletas avena ×3', 'Ayer 12:05', 19500,
      'Listo', MoColors.successBg, MoColors.successInk),
  _Order('#0143', 'Tomás G.', 'T', 'Macarons surtidos', 'Lun 19:30', 16000,
      'Entregado', MoColors.borderSoft, MoColors.inkMuted),
];

class _OrdersCard extends StatelessWidget {
  const _OrdersCard();

  @override
  Widget build(BuildContext context) {
    return DskCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MoR.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: const [
            _OrdersHeader(),
            _OrdersTable(),
          ],
        ),
      ),
    );
  }
}

class _OrdersHeader extends StatelessWidget {
  const _OrdersHeader();

  static const _filters = [
    'Todos',
    'Por confirmar',
    'Preparando',
    'Listo',
    'Entregado',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: MoColors.borderSoft)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Flexible(child: DskSectionTitle('Pedidos recientes')),
          const SizedBox(width: MoSp.x3),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < _filters.length; i++)
                DskPill(_filters[i],
                    active: i == 0,
                    onTap: () =>
                        dskSoon(context, 'Filtrar por "${_filters[i]}" — próximamente')),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrdersTable extends StatelessWidget {
  const _OrdersTable();

  @override
  Widget build(BuildContext context) {
    return Table(
      columnWidths: const {
        0: IntrinsicColumnWidth(),
        1: FlexColumnWidth(1.4),
        2: FlexColumnWidth(2.2),
        3: FlexColumnWidth(1.1),
        4: IntrinsicColumnWidth(),
        5: IntrinsicColumnWidth(),
        6: IntrinsicColumnWidth(),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        _headerRow(),
        for (final o in _orders) _orderRow(o),
      ],
    );
  }

  TableRow _headerRow() {
    const headers = ['#', 'Cliente', 'Producto', 'Cuándo', 'Total', 'Estado', ''];
    return TableRow(
      decoration: const BoxDecoration(
        color: MoColors.creamSoft,
        border: Border(bottom: BorderSide(color: MoColors.borderSoft)),
      ),
      children: [
        for (var i = 0; i < headers.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              headers[i].toUpperCase(),
              textAlign: i == headers.length - 1 ? TextAlign.right : TextAlign.left,
              style: MoType.ui(10, weight: FontWeight.w700).copyWith(
                color: MoColors.inkMuted,
                letterSpacing: 1.2,
              ),
            ),
          ),
      ],
    );
  }

  TableRow _orderRow(_Order o) {
    return TableRow(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: MoColors.borderSoft)),
      ),
      children: [
        // #
        _cell(Text(o.n,
            style: MoType.mono(11).copyWith(color: MoColors.inkMuted))),
        // Cliente
        _cell(Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: MoColors.caramelSoft,
                shape: BoxShape.circle,
              ),
              child: Text(o.initial,
                  style: MoType.display(11, weight: FontWeight.w700)
                      .copyWith(color: MoColors.caramelDark)),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(o.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MoType.ui(12.5, weight: FontWeight.w600)),
            ),
          ],
        )),
        // Producto
        _cell(Text(o.prod,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MoType.ui(12.5).copyWith(color: MoColors.inkSoft))),
        // Cuándo
        _cell(Text(o.when,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MoType.ui(11.5).copyWith(color: MoColors.inkMuted))),
        // Total
        _cell(Text(clp(o.total),
            style: MoType.display(12.5, weight: FontWeight.w700))),
        // Estado
        _cell(Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: o.stBg,
              borderRadius: BorderRadius.circular(MoR.pill),
            ),
            child: Text(o.status,
                style: MoType.ui(11, weight: FontWeight.w700)
                    .copyWith(color: o.stInk)),
          ),
        )),
        // Trailing arrow
        _cell(Text('→',
            textAlign: TextAlign.right,
            style: MoType.ui(12.5).copyWith(color: MoColors.inkMuted))),
      ],
    );
  }

  Widget _cell(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: child,
      );
}

// ─── Activity rail ───────────────────────────────────────────────────────

class _ActivityRail extends StatelessWidget {
  const _ActivityRail();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: const [
        _UrgentActionCard(),
        SizedBox(height: MoR.lg),
        _TopProductsCard(),
        SizedBox(height: MoR.lg),
        _NewReviewCard(),
      ],
    );
  }
}

class _UrgentActionCard extends StatelessWidget {
  const _UrgentActionCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF3CD), Color(0xFFFCE4E0)],
        ),
        border: Border.all(color: const Color(0xFFF0D9D5)),
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const DskEyebrow('Acción requerida', color: MoColors.dangerInk),
          const SizedBox(height: MoSp.x1),
          Text('Camila esperó tu respuesta hace 14 minutos',
              style: MoType.display(17, weight: FontWeight.w600)),
          const SizedBox(height: MoSp.x3),
          Align(
            alignment: Alignment.centerLeft,
            child: DskButton.primary('Confirmar pedido #0148',
                onPressed: () =>
                    dskSoon(context, 'Confirmar pedidos — próximamente')),
          ),
        ],
      ),
    );
  }
}

class _TopProduct {
  final String name;
  final int count;
  final double pct;
  const _TopProduct(this.name, this.count, this.pct);
}

class _TopProductsCard extends StatelessWidget {
  const _TopProductsCard();

  static const _products = <_TopProduct>[
    _TopProduct('Tres leches de chocolate', 22, 1.0),
    _TopProduct('Lemon pie', 18, 0.82),
    _TopProduct('Galletas de avena', 14, 0.64),
    _TopProduct('Red velvet', 11, 0.50),
  ];

  @override
  Widget build(BuildContext context) {
    return DskCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const DskSectionTitle('Top productos · 30 días', size: 16),
          const SizedBox(height: MoSp.x3),
          for (var i = 0; i < _products.length; i++) ...[
            if (i > 0) const SizedBox(height: MoR.md),
            _TopProductRow(_products[i]),
          ],
        ],
      ),
    );
  }
}

class _TopProductRow extends StatelessWidget {
  final _TopProduct product;
  const _TopProductRow(this.product);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MoType.ui(12, weight: FontWeight.w600)),
            ),
            const SizedBox(width: MoSp.x2),
            Text('${product.count} pedidos',
                style: MoType.ui(12).copyWith(color: MoColors.inkMuted)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: product.pct,
            minHeight: 6,
            backgroundColor: MoColors.creamSoft,
            valueColor: const AlwaysStoppedAnimation(MoColors.caramel),
          ),
        ),
      ],
    );
  }
}

class _NewReviewCard extends StatelessWidget {
  const _NewReviewCard();

  @override
  Widget build(BuildContext context) {
    return DskCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          DskSectionTitle(
            'Nueva reseña',
            size: 16,
            trailing: Text('hace 2h',
                style: MoType.ui(10).copyWith(color: MoColors.inkMuted)),
          ),
          const SizedBox(height: MoR.md),
          Text('★★★★★',
              style: MoType.ui(14).copyWith(color: MoColors.starGold)),
          const SizedBox(height: MoSp.x2),
          Text(
            '"El red velvet espectacular. La crema de queso justa, ni muy dulce ni muy salada."',
            style: MoType.display(14, weight: FontWeight.w400)
                .copyWith(fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: MoSp.x3),
          Row(
            children: [
              DskButton.primary('Responder',
                  onPressed: () => dskSoon(context, 'Responder reseñas — próximamente')),
              const SizedBox(width: MoSp.x2),
              DskButton.ghostSmall('Marcar leída',
                  onPressed: () => dskSoon(context, 'Reseña marcada como leída')),
            ],
          ),
        ],
      ),
    );
  }
}
