import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/mock/mock_data.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/mo_avatar.dart';
import '../../widgets/mo_card.dart';
import 'qr_screen.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Más')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(MoSp.x4),
          children: [
            MoCard(
              padding: const EdgeInsets.all(MoSp.x4),
              child: Row(children: [
                MoAvatar(initials: 'VG', size: MoAvatarSize.large),
                const SizedBox(width: MoSp.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(MockData.vero.name,
                          style: MoType.ui(14, weight: FontWeight.w700)),
                      Text('Plan Tiendita',
                          style: MoType.ui(11)
                              .copyWith(color: MoColors.inkMuted)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: MoColors.inkMuted),
              ]),
            ),
            const SizedBox(height: MoSp.x3),
            Container(
              padding: const EdgeInsets.all(MoSp.x4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [MoColors.caramel, MoColors.caramelDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(MoR.md),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PLAN TIENDITA',
                      style: MoType.ui(9, weight: FontWeight.w700)
                          .copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                              letterSpacing: 1.2)),
                  const SizedBox(height: MoSp.x2),
                  Text(
                      '${MockData.vero.leadsUsed} / ${MockData.vero.leadsCap} leads este mes',
                      style: MoType.display(17, weight: FontWeight.w700)
                          .copyWith(color: Colors.white)),
                  const SizedBox(height: MoSp.x3),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(MoR.pill),
                    child: LinearProgressIndicator(
                      value: MockData.vero.leadsUsed /
                          MockData.vero.leadsCap,
                      minHeight: 6,
                      backgroundColor: Colors.white.withValues(alpha: 0.25),
                      valueColor: const AlwaysStoppedAnimation(Colors.white),
                    ),
                  ),
                  const SizedBox(height: MoSp.x3),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: MoColors.caramelDark,
                    ),
                    onPressed: () {},
                    child: const Text('Cambiar a Pro'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: MoSp.x4),
            ..._items(context).map((it) => Padding(
                  padding: const EdgeInsets.only(bottom: MoSp.x2),
                  child: _MenuItem(item: it),
                )),
          ],
        ),
      ),
    );
  }

  List<_MenuItemData> _items(BuildContext context) => [
        _MenuItemData('🎫', 'Cupones', 'Pro', () {}),
        _MenuItemData('👥', 'Clientes', 'Tus mejores y los flagged', () {}),
        _MenuItemData('⭐', 'Reseñas', 'Responder y moderar', () {}),
        _MenuItemData('📷', 'QR y compartir',
            'Imprime un cartel para tu edificio', () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const QrScreen()));
        }),
        _MenuItemData(
            '🏪', 'Editar tienda', 'Nombre, color, horarios', () {}),
        _MenuItemData('⚙️', 'Configuración', 'Cuenta y notifs', () {}),
        _MenuItemData('💬', 'Ayuda', '¿Cómo funciona myoning?', () {}),
        _MenuItemData('↩', 'Volver al inicio', '', () => context.go('/')),
      ];
}

class _MenuItemData {
  final String emoji;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  const _MenuItemData(this.emoji, this.label, this.subtitle, this.onTap);
}

class _MenuItem extends StatelessWidget {
  final _MenuItemData item;
  const _MenuItem({required this.item});

  @override
  Widget build(BuildContext context) {
    return MoCard(
      padding: const EdgeInsets.all(MoSp.x3),
      onTap: item.onTap,
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: MoColors.creamSoft,
            borderRadius: BorderRadius.circular(MoR.sm),
          ),
          child: Text(item.emoji, style: const TextStyle(fontSize: 22)),
        ),
        const SizedBox(width: MoSp.x3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.label,
                  style: MoType.ui(13, weight: FontWeight.w600)),
              if (item.subtitle != null && item.subtitle!.isNotEmpty)
                Text(item.subtitle!,
                    style: MoType.ui(11)
                        .copyWith(color: MoColors.inkMuted)),
            ],
          ),
        ),
        const Icon(Icons.chevron_right, color: MoColors.inkMuted),
      ]),
    );
  }
}
