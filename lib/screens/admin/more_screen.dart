import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/owned_store.dart';
import '../../services/auth_service.dart';
import '../../services/owner_api.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../util/initials.dart';
import '../../widgets/mo_avatar.dart';
import '../../widgets/mo_card.dart';
import '../../widgets/mo_shimmer.dart';
import 'qr_screen.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(ownerDashboardProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Más')),
      body: SafeArea(
        child: dashboardAsync.when(
          loading: () => ListView(
            padding: const EdgeInsets.all(MoSp.x4),
            children: [
              MoShimmer.orderCard(),
              const SizedBox(height: MoSp.x3),
              MoShimmer.orderCard(),
            ],
          ),
          error: (e, _) => _err(),
          data: (dashboard) {
            return ListView(
              padding: const EdgeInsets.all(MoSp.x4),
              children: [
                _OwnerCard(
                  ownerPhone: dashboard?.owner.phoneE164 ?? '',
                  storeName: dashboard?.firstStore?.name,
                ),
                const SizedBox(height: MoSp.x3),
                if (dashboard?.firstStore != null) ...[
                  _PlanCard(store: dashboard!.firstStore!),
                  const SizedBox(height: MoSp.x4),
                ],
                ..._items(context, ref, dashboard?.firstStore).map(
                  (it) => Padding(
                    padding: const EdgeInsets.only(bottom: MoSp.x2),
                    child: _MenuItem(item: it),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _err() => Center(
        child: Text('No pudimos cargar tu cuenta',
            style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
      );

  List<_MenuItemData> _items(
      BuildContext context, WidgetRef ref, OwnedStore? store) {
    return [
      if (store != null)
        _MenuItemData('📷', 'QR y compartir',
            'Imprime un cartel con tu link', () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => QrScreen(store: store)),
          );
        }),
      _MenuItemData('💬', 'Ayuda', '¿Cómo funciona myoning?', () {}),
      _MenuItemData('🚪', 'Cerrar sesión', '', () async {
        await ref.read(authServiceProvider.notifier).logout();
        if (context.mounted) context.go('/');
      }),
      _MenuItemData('↩', 'Volver al inicio', '', () => context.go('/')),
    ];
  }
}

class _OwnerCard extends StatelessWidget {
  final String ownerPhone;
  final String? storeName;
  const _OwnerCard({required this.ownerPhone, this.storeName});

  @override
  Widget build(BuildContext context) {
    final label = storeName ?? 'Tu cuenta';
    return MoCard(
      padding: const EdgeInsets.all(MoSp.x4),
      child: Row(children: [
        MoAvatar(initials: initials(label), size: MoAvatarSize.large),
        const SizedBox(width: MoSp.x3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: MoType.ui(14, weight: FontWeight.w700)),
              if (ownerPhone.isNotEmpty)
                Text(ownerPhone,
                    style: MoType.mono(11)
                        .copyWith(color: MoColors.inkMuted)),
            ],
          ),
        ),
      ]),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final OwnedStore store;
  const _PlanCard({required this.store});

  @override
  Widget build(BuildContext context) {
    return Container(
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
              style: MoType.ui(9, weight: FontWeight.w700).copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                  letterSpacing: 1.2)),
          const SizedBox(height: MoSp.x2),
          Text('${store.leadsUsed} / ${store.leadsCap} leads este mes',
              style: MoType.display(17, weight: FontWeight.w700)
                  .copyWith(color: Colors.white)),
          const SizedBox(height: MoSp.x3),
          ClipRRect(
            borderRadius: BorderRadius.circular(MoR.pill),
            child: LinearProgressIndicator(
              value:
                  store.leadsCap == 0 ? 0 : store.leadsUsed / store.leadsCap,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation(Colors.white),
            ),
          ),
        ],
      ),
    );
  }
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
