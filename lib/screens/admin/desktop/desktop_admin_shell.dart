import 'package:flutter/material.dart';

import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import 'ajustes_screen.dart';
import 'clientes_screen.dart';
import 'cupones_screen.dart';
import 'desktop_kit.dart';
import 'metricas_screen.dart';
import 'pedidos_screen.dart';
import 'productos_screen.dart';
import 'resenas_screen.dart';
import 'tienda_editor_screen.dart';

/// Sections of the desktop admin (Entrega 5). Each maps to a sidebar item.
enum DeskSection {
  pedidos('Pedidos', Icons.receipt_long_outlined, Icons.receipt_long, badge: 3),
  productos('Productos', Icons.inventory_2_outlined, Icons.inventory_2),
  tienda('Diseñar tienda', Icons.dashboard_customize_outlined, Icons.dashboard_customize),
  metricas('Métricas', Icons.insights_outlined, Icons.insights),
  inbox('Inbox', Icons.mail_outline, Icons.mail, badge: 2),
  clientes('Clientes', Icons.people_outline, Icons.people),
  resenas('Reseñas', Icons.star_outline, Icons.star),
  cupones('Cupones', Icons.local_offer_outlined, Icons.local_offer),
  ajustes('Ajustes', Icons.settings_outlined, Icons.settings);

  const DeskSection(this.label, this.icon, this.activeIcon, {this.badge});
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final int? badge;
}

/// The 1280px+ desktop admin shell: fixed 232px sidebar + scrollable work area.
/// Below the desktop breakpoint the router falls back to the mobile AdminShell.
class DesktopAdminShell extends StatefulWidget {
  final DeskSection initial;
  const DesktopAdminShell({super.key, this.initial = DeskSection.pedidos});

  @override
  State<DesktopAdminShell> createState() => _DesktopAdminShellState();
}

class _DesktopAdminShellState extends State<DesktopAdminShell> {
  late DeskSection _active = widget.initial;

  void _go(DeskSection s) => setState(() => _active = s);

  Widget _content() {
    switch (_active) {
      case DeskSection.pedidos:
        return const DesktopPedidosScreen();
      case DeskSection.productos:
        return const DesktopProductosScreen();
      case DeskSection.tienda:
        return const DesktopTiendaEditorScreen();
      case DeskSection.metricas:
        return const DesktopMetricasScreen();
      case DeskSection.clientes:
        return const DesktopClientesScreen();
      case DeskSection.resenas:
        return const DesktopResenasScreen();
      case DeskSection.cupones:
        return const DesktopCuponesScreen();
      case DeskSection.ajustes:
        return const DesktopAjustesScreen();
      case DeskSection.inbox:
        return _DeskPlaceholder(section: _active);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kDeskBg,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Sidebar(active: _active, onSelect: _go),
          Expanded(
            child: _content(),
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final DeskSection active;
  final ValueChanged<DeskSection> onSelect;
  const _Sidebar({required this.active, required this.onSelect});

  // Main nav vs. the utility cluster below the divider.
  static const _main = [
    DeskSection.pedidos,
    DeskSection.productos,
    DeskSection.tienda,
    DeskSection.metricas,
    DeskSection.inbox,
    DeskSection.clientes,
    DeskSection.resenas,
    DeskSection.cupones,
  ];
  static const _utility = [DeskSection.ajustes];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 232,
      decoration: const BoxDecoration(
        color: MoColors.white,
        border: Border(right: BorderSide(color: MoColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _StoreHeader(),
          const SizedBox(height: MoSp.x4),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (final s in _main)
                  _NavItem(section: s, active: s == active, onTap: () => onSelect(s)),
                Container(
                  height: 1,
                  margin: const EdgeInsets.fromLTRB(8, 12, 8, 12),
                  color: MoColors.borderSoft,
                ),
                for (final s in _utility)
                  _NavItem(section: s, active: s == active, onTap: () => onSelect(s)),
                _UtilityLink(
                  label: 'QR de mi tienda',
                  icon: Icons.qr_code_2,
                  onTap: () => dskSoon(context, 'Tu QR para imprimir — próximamente'),
                ),
                _UtilityLink(
                  label: 'Ayuda',
                  icon: Icons.help_outline,
                  onTap: () => dskSoon(context, 'Centro de ayuda — próximamente'),
                ),
              ],
            ),
          ),
          const SizedBox(height: MoSp.x3),
          const _PlanCard(),
        ],
      ),
    );
  }
}

class _StoreHeader extends StatelessWidget {
  const _StoreHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: MoColors.caramelSoft,
              borderRadius: BorderRadius.circular(MoR.sm),
            ),
            child: Text('VG',
                style: MoType.display(14, weight: FontWeight.w700)
                    .copyWith(color: MoColors.caramelDark)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Las tortas de Vero',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MoType.ui(13, weight: FontWeight.w700)),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                          color: MoColors.wa, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 4),
                    Text('Tienda activa',
                        style: MoType.ui(10.5).copyWith(color: MoColors.inkMuted)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final DeskSection section;
  final bool active;
  final VoidCallback onTap;
  const _NavItem({required this.section, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: Material(
        color: active ? MoColors.caramelSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(MoR.sm),
        child: InkWell(
          borderRadius: BorderRadius.circular(MoR.sm),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Icon(active ? section.activeIcon : section.icon,
                    size: 17,
                    color: active ? MoColors.caramel : MoColors.inkMuted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(section.label,
                      style: MoType.ui(12.5,
                              weight: active ? FontWeight.w700 : FontWeight.w500)
                          .copyWith(
                              color: active ? MoColors.caramelDark : MoColors.inkSoft)),
                ),
                if (section.badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                    decoration: BoxDecoration(
                      color: MoColors.caramel,
                      borderRadius: BorderRadius.circular(MoR.pill),
                    ),
                    child: Text('${section.badge}',
                        style: MoType.ui(10, weight: FontWeight.w700)
                            .copyWith(color: MoColors.white)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UtilityLink extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _UtilityLink({required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(MoR.sm),
        child: InkWell(
          borderRadius: BorderRadius.circular(MoR.sm),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Icon(icon, size: 17, color: MoColors.inkMuted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(label,
                      style: MoType.ui(12.5).copyWith(color: MoColors.inkSoft)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MoColors.creamSoft,
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DskEyebrow('Tu plan', color: MoColors.caramel),
          const SizedBox(height: 4),
          Text('Tiendita gratis', style: MoType.ui(12.5, weight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('12/30 pedidos del mes',
              style: MoType.ui(11).copyWith(color: MoColors.inkSoft)),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: 0.40,
              minHeight: 4,
              backgroundColor: MoColors.border,
              valueColor: const AlwaysStoppedAnimation(MoColors.caramel),
            ),
          ),
          const SizedBox(height: 10),
          DskButton.primary('Subir a Pro',
              onPressed: () => dskSoon(context, 'Planes Pro — próximamente')),
        ],
      ),
    );
  }
}

/// Temporary placeholder shown until a section's screen is wired in.
class _DeskPlaceholder extends StatelessWidget {
  final DeskSection section;
  const _DeskPlaceholder({required this.section});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(section.icon, size: 40, color: MoColors.inkMuted),
          const SizedBox(height: MoSp.x3),
          Text(section.label, style: MoType.display(22, weight: FontWeight.w600)),
          const SizedBox(height: MoSp.x1),
          Text('Próximamente',
              style: MoType.ui(13).copyWith(color: MoColors.inkMuted)),
        ],
      ),
    );
  }
}
