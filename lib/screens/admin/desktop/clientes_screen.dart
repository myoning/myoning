import 'package:flutter/material.dart';

import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../../../util/clp.dart';
import 'desktop_kit.dart';

/// Desktop admin — "Clientes" screen (Entrega 5).
///
/// Recreates the customers view from the design source: a header, a search +
/// filter toolbar, and a single bordered card holding the customers table.
/// Each row carries an avatar (caramel for normal/top, danger tint for flagged
/// neighbours), the customer's department, order count, lifetime spend, a
/// status badge and the last-purchase date. Rows highlight on hover and are
/// clickable (static here — a real build would open a history drawer).
///
/// The surrounding [DesktopAdminShell] supplies the sidebar and the scrollable
/// work area; this widget is just the scrollable content.
class DesktopClientesScreen extends StatelessWidget {
  const DesktopClientesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
          DskDemoBanner(),
          _Header(),
          _Toolbar(),
          _TablePane(),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Clientes', style: MoType.display(28, weight: FontWeight.w600)),
          const SizedBox(height: MoSp.x1),
          Text(
            'Las personas de tu edificio que ya te compraron.',
            style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
          ),
        ],
      ),
    );
  }
}

// ─── Toolbar (search + filters) ────────────────────────────────────────────

class _Toolbar extends StatelessWidget {
  const _Toolbar();

  static const _filters = ['Todos', 'Top', 'Marcados'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x7, 0, MoSp.x7, MoSp.x4),
      child: Row(
        children: [
          const SizedBox(width: 280, child: _SearchField()),
          const SizedBox(width: MoSp.x3),
          for (var i = 0; i < _filters.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            DskPill(_filters[i],
                active: i == 0,
                onTap: () =>
                    dskSoon(context, 'Filtrar "${_filters[i]}" — próximamente')),
          ],
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField();

  @override
  Widget build(BuildContext context) {
    return TextField(
      enabled: false,
      style: MoType.ui(12.5).copyWith(color: MoColors.ink),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: MoColors.white,
        hintText: 'Buscar cliente…',
        hintStyle: MoType.ui(12.5).copyWith(color: MoColors.inkMuted),
        prefixIcon: const Icon(Icons.search, size: 16, color: MoColors.inkMuted),
        prefixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MoR.md),
          borderSide: const BorderSide(color: MoColors.border),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MoR.md),
          borderSide: const BorderSide(color: MoColors.border),
        ),
      ),
    );
  }
}

// ─── Table ──────────────────────────────────────────────────────────────────

enum _Tier { top, normal, flagged }

class _Customer {
  final String name;
  final String initials;
  final String depto;
  final int orders;
  final int spent;
  final _Tier tier;
  final String lastBuy;
  const _Customer(this.name, this.initials, this.depto, this.orders,
      this.spent, this.tier, this.lastBuy);
}

const _customers = <_Customer>[
  _Customer('Camila Rojas', 'CR', 'Torre A · 802', 24, 312000, _Tier.top,
      'Hace 14 min'),
  _Customer('Felipe Soto', 'FS', 'Torre A · 1104', 18, 224500, _Tier.top,
      'Hoy 09:22'),
  _Customer('Antonia Lagos', 'AL', 'Torre B · 503', 11, 138000, _Tier.normal,
      'Ayer 18:40'),
  _Customer('Diego Muñoz', 'DM', 'Torre B · 207', 7, 96000, _Tier.normal,
      'Ayer 14:10'),
  _Customer('Sofía Pizarro', 'SP', 'Torre A · 410', 5, 61500, _Tier.normal,
      'Lun 12:05'),
  _Customer('Tomás Gutiérrez', 'TG', 'Torre C · 901', 3, 38000, _Tier.flagged,
      'Hace 6 días'),
  _Customer('Valentina Reyes', 'VR', 'Torre C · 1502', 1, 12000, _Tier.flagged,
      'Hace 3 sem.'),
];

class _TablePane extends StatelessWidget {
  const _TablePane();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x7, 0, MoSp.x7, MoSp.x7),
      child: DskCard(
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(MoR.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _HeaderRow(),
              for (final c in _customers) _CustomerRow(c),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared column layout so the header and body rows line up exactly.
class _Cols {
  static const cliente = 28; // flex
  static const depto = 18;
  static const pedidos = 12;
  static const total = 16;
  static const estado = 14;
  static const ultima = 16;
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    Widget h(String t, int flex, {TextAlign align = TextAlign.left}) => Expanded(
          flex: flex,
          child: Text(
            t.toUpperCase(),
            textAlign: align,
            style: MoType.ui(10, weight: FontWeight.w700).copyWith(
              color: MoColors.inkMuted,
              letterSpacing: 1.2,
            ),
          ),
        );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: MoColors.creamSoft,
        border: Border(bottom: BorderSide(color: MoColors.borderSoft)),
      ),
      child: Row(
        children: [
          h('Cliente', _Cols.cliente),
          h('Depto', _Cols.depto),
          h('Pedidos', _Cols.pedidos),
          h('Total gastado', _Cols.total),
          h('Estado', _Cols.estado),
          h('Última compra', _Cols.ultima, align: TextAlign.right),
        ],
      ),
    );
  }
}

class _CustomerRow extends StatefulWidget {
  final _Customer c;
  const _CustomerRow(this.c);

  @override
  State<_CustomerRow> createState() => _CustomerRowState();
}

class _CustomerRowState extends State<_CustomerRow> {
  bool _hover = false;

  ({Color bg, Color ink, String label}) get _badge {
    switch (widget.c.tier) {
      case _Tier.top:
        return (bg: MoColors.successBg, ink: MoColors.successInk, label: 'Top');
      case _Tier.normal:
        return (
          bg: MoColors.borderSoft,
          ink: MoColors.inkMuted,
          label: 'Normal'
        );
      case _Tier.flagged:
        return (
          bg: MoColors.dangerBg,
          ink: MoColors.dangerInk,
          label: 'Marcado'
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final flagged = c.tier == _Tier.flagged;
    final badge = _badge;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () =>
            dskSoon(context, 'Historial de ${c.name} — próximamente'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _hover ? MoColors.creamSoft : MoColors.white,
            border: const Border(
              bottom: BorderSide(color: MoColors.borderSoft),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Cliente
              Expanded(
                flex: _Cols.cliente,
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: flagged
                            ? MoColors.dangerBg
                            : MoColors.caramelSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        c.initials,
                        style: MoType.display(11, weight: FontWeight.w700)
                            .copyWith(
                          color: flagged
                              ? MoColors.dangerInk
                              : MoColors.caramelDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: MoSp.x2),
                    Flexible(
                      child: Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MoType.ui(12.5, weight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              // Depto
              Expanded(
                flex: _Cols.depto,
                child: Text(
                  c.depto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MoType.ui(12).copyWith(color: MoColors.inkSoft),
                ),
              ),
              // Pedidos
              Expanded(
                flex: _Cols.pedidos,
                child: Text(
                  '${c.orders}',
                  style: MoType.ui(12.5, weight: FontWeight.w600)
                      .copyWith(color: MoColors.ink),
                ),
              ),
              // Total gastado
              Expanded(
                flex: _Cols.total,
                child: Text(
                  clp(c.spent),
                  style: MoType.display(12.5, weight: FontWeight.w700),
                ),
              ),
              // Estado
              Expanded(
                flex: _Cols.estado,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: badge.bg,
                      borderRadius: BorderRadius.circular(MoR.pill),
                    ),
                    child: Text(
                      badge.label,
                      style: MoType.ui(11, weight: FontWeight.w700)
                          .copyWith(color: badge.ink),
                    ),
                  ),
                ),
              ),
              // Última compra
              Expanded(
                flex: _Cols.ultima,
                child: Text(
                  c.lastBuy,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MoType.ui(11.5).copyWith(color: MoColors.inkMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
