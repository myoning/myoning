import 'package:flutter/material.dart';

import '../../data/models/store.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// F4 — Placeholder neutro de tiendas. Cálido, no agresivo, sin logo grande.
class EmptyStore extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? action;
  final IconData icon;

  const EmptyStore({
    super.key,
    required this.title,
    required this.subtitle,
    this.action,
    this.icon = Icons.storefront_outlined,
  });

  factory EmptyStore.notFound({required String slug}) => EmptyStore(
        title: 'No encontramos esta tienda',
        subtitle:
            'Quizás cambió de nombre o todavía no se publicó.\n($slug)',
        icon: Icons.travel_explore_outlined,
      );

  factory EmptyStore.paused({required Store store}) => EmptyStore(
        title: 'Esta tienda está en pausa',
        subtitle:
            'La dueña está descansando. Vuelve pronto a ver si abrió.',
        icon: Icons.pause_circle_outline,
      );

  factory EmptyStore.noProducts({required Store store}) => EmptyStore(
        title: 'Aún no hay productos',
        subtitle: 'Esta tienda todavía está armando su catálogo.',
        icon: Icons.inventory_2_outlined,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MoColors.cream,
      width: double.infinity,
      padding: const EdgeInsets.all(MoSp.x6),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [MoColors.caramelSoft, MoColors.cream],
              ),
            ),
            child: Icon(icon, size: 36, color: MoColors.caramelDark),
          ),
          const SizedBox(height: MoSp.x4),
          Text(title,
              textAlign: TextAlign.center,
              style: MoType.display(19, weight: FontWeight.w600)),
          const SizedBox(height: MoSp.x2),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
          if (action != null) ...[
            const SizedBox(height: MoSp.x4),
            action!,
          ],
          const SizedBox(height: MoSp.x6),
          Text('myoning',
              style: MoType.display(11, weight: FontWeight.w600)
                  .copyWith(color: MoColors.inkMuted)),
        ],
      ),
    );
  }
}
