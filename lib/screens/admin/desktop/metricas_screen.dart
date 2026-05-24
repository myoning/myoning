import 'package:flutter/material.dart';

import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../../../util/clp.dart';
import 'desktop_kit.dart';

/// Métricas (Entrega 5, desktop admin). Period switcher + 2×2 KPI grid, a
/// daily-sales bar chart drawn with plain widgets (no chart packages), a
/// "Top productos" proportion-bar list and a small orders table with CSV
/// export. All copy es-CL, prices via [clp]. Mock data.
class DesktopMetricasScreen extends StatelessWidget {
  const DesktopMetricasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
          DskDemoBanner(),
          _Header(),
          _PeriodSwitcher(),
          SizedBox(height: MoSp.x5),
          Padding(
            padding: kDeskPadX,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _KpiGrid(),
                SizedBox(height: MoSp.x4),
                _DailySalesCard(),
                SizedBox(height: MoSp.x4),
                _TopProductsCard(),
                SizedBox(height: MoSp.x4),
                _OrdersCard(),
                SizedBox(height: MoSp.x7),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x7, MoSp.x6, MoSp.x7, MoSp.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Métricas', style: MoType.display(28, weight: FontWeight.w600)),
          const SizedBox(height: MoSp.x1),
          Text('Cómo le va a tu tienda este período',
              style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
        ],
      ),
    );
  }
}

class _PeriodSwitcher extends StatelessWidget {
  const _PeriodSwitcher();

  static const _periods = ['7 días', '30 días', 'Mes', 'Año', 'Personalizado'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: kDeskPadX,
      child: Wrap(
        spacing: MoSp.x2,
        runSpacing: MoSp.x2,
        children: [
          for (final p in _periods)
            DskPill(p,
                active: p == '30 días',
                onTap: () => dskSoon(context, 'Período "$p" — próximamente')),
        ],
      ),
    );
  }
}

// ── KPIs ────────────────────────────────────────────────────────────────────

class _Kpi {
  final String label;
  final String value;
  final String delta;
  const _Kpi(this.label, this.value, this.delta);
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid();

  @override
  Widget build(BuildContext context) {
    final kpis = [
      _Kpi('Ventas', clp(842500), '+24%'),
      const _Kpi('Pedidos', '48', '+12%'),
      const _Kpi('Visitas', '1.240', '+8%'),
      const _Kpi('Conversión', '3,9%', '+0,4 pts'),
    ];
    // 2×2 grid: two rows of two cards each.
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _KpiCard(kpi: kpis[0])),
            const SizedBox(width: MoSp.x4),
            Expanded(child: _KpiCard(kpi: kpis[1])),
          ],
        ),
        const SizedBox(height: MoSp.x4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _KpiCard(kpi: kpis[2])),
            const SizedBox(width: MoSp.x4),
            Expanded(child: _KpiCard(kpi: kpis[3])),
          ],
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  final _Kpi kpi;
  const _KpiCard({required this.kpi});

  @override
  Widget build(BuildContext context) {
    return DskCard(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(kpi.label,
              style: MoType.ui(11.5, weight: FontWeight.w600)
                  .copyWith(color: MoColors.inkMuted)),
          const SizedBox(height: MoSp.x2),
          Text(kpi.value, style: MoType.display(32, weight: FontWeight.w700)),
          const SizedBox(height: MoSp.x1),
          Row(
            children: [
              Icon(Icons.arrow_upward, size: 13, color: MoColors.caramel),
              const SizedBox(width: 3),
              Text(kpi.delta,
                  style: MoType.ui(11.5, weight: FontWeight.w600)
                      .copyWith(color: MoColors.caramel)),
              const SizedBox(width: 6),
              Text('vs. período anterior',
                  style: MoType.ui(11).copyWith(color: MoColors.inkMuted)),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Daily sales (lightweight bar chart) ──────────────────────────────────────

class _DailySalesCard extends StatelessWidget {
  const _DailySalesCard();

  // ~14 days of mock daily sales (CLP, thousands). Heights normalize to max.
  static const _days = <int>[
    42, 38, 55, 61, 48, 72, 90, 65, 58, 80, 95, 70, 84, 99,
  ];

  @override
  Widget build(BuildContext context) {
    final maxVal = _days.reduce((a, b) => a > b ? a : b);
    return DskCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DskSectionTitle('Ventas diarias'),
          const SizedBox(height: MoSp.x1),
          Text('Últimos 14 días',
              style: MoType.ui(11.5).copyWith(color: MoColors.inkMuted)),
          const SizedBox(height: MoSp.x5),
          SizedBox(
            height: 220,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < _days.length; i++) ...[
                  Expanded(
                    child: _Bar(
                      fraction: _days[i] / maxVal,
                      // Subtle accent on the peak day.
                      color: _days[i] == maxVal
                          ? MoColors.caramelDark
                          : MoColors.caramel,
                    ),
                  ),
                  if (i != _days.length - 1) const SizedBox(width: MoSp.x2),
                ],
              ],
            ),
          ),
          const SizedBox(height: MoSp.x3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Hace 14 días',
                  style: MoType.ui(10.5).copyWith(color: MoColors.inkMuted)),
              Text('Hoy',
                  style: MoType.ui(10.5).copyWith(color: MoColors.inkMuted)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double fraction;
  final Color color;
  const _Bar({required this.fraction, required this.color});

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.bottomCenter,
      heightFactor: fraction.clamp(0.04, 1.0),
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        ),
      ),
    );
  }
}

// ── Top productos (proportion bars) ──────────────────────────────────────────

class _TopProduct {
  final String name;
  final int orders;
  final double pct; // 0..1 relative to the leader
  const _TopProduct(this.name, this.orders, this.pct);
}

class _TopProductsCard extends StatelessWidget {
  const _TopProductsCard();

  static const _items = <_TopProduct>[
    _TopProduct('Tres leches de chocolate', 22, 1),
    _TopProduct('Lemon pie', 18, 0.82),
    _TopProduct('Galletas de avena', 14, 0.64),
    _TopProduct('Red velvet', 11, 0.50),
    _TopProduct('Brownie de nuez', 8, 0.36),
  ];

  @override
  Widget build(BuildContext context) {
    return DskCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DskSectionTitle('Top productos'),
          const SizedBox(height: MoSp.x4),
          for (var i = 0; i < _items.length; i++) ...[
            _ProportionRow(item: _items[i]),
            if (i != _items.length - 1) const SizedBox(height: MoSp.x3),
          ],
        ],
      ),
    );
  }
}

class _ProportionRow extends StatelessWidget {
  final _TopProduct item;
  const _ProportionRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(item.name, style: MoType.ui(12.5, weight: FontWeight.w600)),
            Text('${item.orders} pedidos',
                style: MoType.ui(12).copyWith(color: MoColors.inkMuted)),
          ],
        ),
        const SizedBox(height: MoSp.x1),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: Stack(
            children: [
              Container(height: 6, color: MoColors.creamSoft),
              FractionallySizedBox(
                widthFactor: item.pct.clamp(0.0, 1.0),
                child: Container(height: 6, color: MoColors.caramel),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Pedidos table + CSV export ───────────────────────────────────────────────

class _OrderRow {
  final String id;
  final String customer;
  final String product;
  final String when;
  final int total;
  final String status;
  final Color statusBg;
  final Color statusInk;
  const _OrderRow(this.id, this.customer, this.product, this.when, this.total,
      this.status, this.statusBg, this.statusInk);
}

class _OrdersCard extends StatelessWidget {
  const _OrdersCard();

  static final _rows = <_OrderRow>[
    _OrderRow('#0148', 'Camila R.', 'Tres leches + 2 lemon pie', 'Hace 14 min',
        48000, 'Por confirmar', MoColors.warnBg, MoColors.warnInk),
    _OrderRow('#0147', 'Felipe S.', 'Red velvet · sin gluten', 'Hoy 09:22',
        22000, 'Por confirmar', MoColors.warnBg, MoColors.warnInk),
    _OrderRow('#0146', 'Antonia L.', 'Brownie de nuez · ×2', 'Ayer 18:40',
        24000, 'Preparando', MoColors.caramelSoft, MoColors.caramelDark),
    _OrderRow('#0145', 'Diego M.', 'Cheesecake', 'Ayer 14:10', 22000, 'Listo',
        MoColors.successBg, MoColors.successInk),
    _OrderRow('#0144', 'Sofía P.', 'Galletas de avena ×3', 'Ayer 12:05', 19500,
        'Entregado', MoColors.creamSoft, MoColors.inkMuted),
  ];

  @override
  Widget build(BuildContext context) {
    return DskCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: DskSectionTitle(
              'Pedidos',
              trailing: DskButton.ghost('Exportar CSV',
                  icon: Icons.download_outlined,
                  onPressed: () => dskSoon(context, 'Exportar CSV — próximamente')),
            ),
          ),
          const _OrdersHeaderRow(),
          for (final r in _rows) _OrdersDataRow(row: r),
          const SizedBox(height: MoSp.x2),
        ],
      ),
    );
  }
}

class _OrdersHeaderRow extends StatelessWidget {
  const _OrdersHeaderRow();

  @override
  Widget build(BuildContext context) {
    Widget h(String t) => Text(t.toUpperCase(),
        style: MoType.ui(10, weight: FontWeight.w700)
            .copyWith(color: MoColors.inkMuted, letterSpacing: 1.2));
    return Container(
      color: MoColors.creamSoft,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Row(
        children: [
          SizedBox(width: 64, child: h('#')),
          Expanded(flex: 3, child: h('Cliente')),
          Expanded(flex: 4, child: h('Producto')),
          Expanded(flex: 3, child: h('Cuándo')),
          Expanded(flex: 2, child: h('Total')),
          SizedBox(width: 120, child: h('Estado')),
        ],
      ),
    );
  }
}

class _OrdersDataRow extends StatelessWidget {
  final _OrderRow row;
  const _OrdersDataRow({required this.row});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: MoColors.borderSoft)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 64,
            child: Text(row.id,
                style: MoType.mono(11).copyWith(color: MoColors.inkMuted)),
          ),
          Expanded(
            flex: 3,
            child: Text(row.customer,
                style: MoType.ui(12.5, weight: FontWeight.w600)),
          ),
          Expanded(
            flex: 4,
            child: Text(row.product,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MoType.ui(12.5).copyWith(color: MoColors.inkSoft)),
          ),
          Expanded(
            flex: 3,
            child: Text(row.when,
                style: MoType.ui(11.5).copyWith(color: MoColors.inkMuted)),
          ),
          Expanded(
            flex: 2,
            child: Text(clp(row.total),
                style: MoType.display(13, weight: FontWeight.w700)),
          ),
          SizedBox(
            width: 120,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: row.statusBg,
                  borderRadius: BorderRadius.circular(MoR.pill),
                ),
                child: Text(row.status,
                    style: MoType.ui(11, weight: FontWeight.w700)
                        .copyWith(color: row.statusInk)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
