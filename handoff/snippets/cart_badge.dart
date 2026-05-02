// lib/widgets/cart_badge.dart
//
// F1 — Carritos abiertos visibles en pantalla de Pedidos.
// Bottom-half de la home del admin: sección colapsable.

import 'package:flutter/material.dart';
import '../theme/mo_theme.dart';

class OpenCart {
  final String name;
  final String dpto;
  final String items;
  final int total;
  final String when;
  OpenCart({required this.name, required this.dpto, required this.items, required this.total, required this.when});
}

class OpenCartsSection extends StatelessWidget {
  final List<OpenCart> carts;
  const OpenCartsSection({super.key, required this.carts});

  @override
  Widget build(BuildContext context) {
    if (carts.isEmpty) return const SizedBox.shrink();

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: false,
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        title: Row(
          children: [
            Text('Carritos abiertos', style: MoType.display(15, weight: FontWeight.w600)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: MoColors.borderSoft,
                borderRadius: BorderRadius.circular(MoR.pill),
              ),
              child: Text(
                '${carts.length}',
                style: MoType.ui(10, weight: FontWeight.w700, color: MoColors.inkMuted),
              ),
            ),
            const Spacer(),
            Text('${carts.length} ${carts.length == 1 ? 'persona' : 'personas'}',
              style: MoType.ui(11, color: MoColors.inkMuted)),
          ],
        ),
        children: carts.map((c) => _OpenCartRow(cart: c)).toList(),
      ),
    );
  }
}

class _OpenCartRow extends StatelessWidget {
  final OpenCart cart;
  const _OpenCartRow({required this.cart});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: MoSp.x2),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MoColors.creamSoft,
        border: Border.all(color: MoColors.borderSoft),
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: MoColors.borderSoft,
            ),
            alignment: Alignment.center,
            child: Text(
              cart.name.split(' ').take(2).map((w) => w[0]).join(),
              style: MoType.display(11, weight: FontWeight.w700, color: MoColors.inkMuted),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('${cart.name} · ${cart.dpto}',
                      style: MoType.ui(12, weight: FontWeight.w600, color: MoColors.inkSoft)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(cart.items, style: MoType.ui(11, color: MoColors.inkMuted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(clp(cart.total),
                style: MoType.display(13, weight: FontWeight.w700, color: MoColors.inkSoft)),
              Text(cart.when, style: MoType.ui(10, color: MoColors.inkMuted)),
            ],
          ),
        ],
      ),
    );
  }
}
