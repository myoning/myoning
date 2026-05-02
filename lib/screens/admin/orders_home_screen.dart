import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/owned_store.dart';
import '../../services/owner_api.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../util/clp.dart';
import '../../util/initials.dart';
import '../../widgets/mo_avatar.dart';
import '../../widgets/mo_button.dart';
import '../../widgets/mo_card.dart';
import '../../widgets/mo_kpi.dart';
import '../../widgets/mo_shimmer.dart';

class OrdersHomeScreen extends ConsumerWidget {
  const OrdersHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(ownerDashboardProvider);

    return SafeArea(
      child: dashboardAsync.when(
        loading: () => _shimmer(),
        error: (e, _) => _errorState(context, ref, e),
        data: (dashboard) {
          if (dashboard == null || !dashboard.hasStore) {
            return _NoStoreYet();
          }
          return _Loaded(store: dashboard.firstStore!);
        },
      ),
    );
  }

  Widget _shimmer() {
    return ListView(
      padding: const EdgeInsets.all(MoSp.x4),
      children: [
        MoShimmer.orderCard(),
        const SizedBox(height: MoSp.x3),
        MoShimmer.orderCard(),
      ],
    );
  }

  Widget _errorState(BuildContext context, WidgetRef ref, Object e) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MoSp.x6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off,
                size: 36, color: MoColors.inkMuted),
            const SizedBox(height: MoSp.x3),
            Text('No pudimos cargar tu tienda',
                style: MoType.display(17, weight: FontWeight.w600)),
            const SizedBox(height: MoSp.x2),
            Text('Revisa tu conexión y reintenta.',
                textAlign: TextAlign.center,
                style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
            const SizedBox(height: MoSp.x4),
            MoButtonSecondary(
              label: 'Reintentar',
              onPressed: () => ref.invalidate(ownerDashboardProvider),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoStoreYet extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MoSp.x6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: MoColors.caramelSoft,
              ),
              child: Icon(Icons.storefront_outlined,
                  size: 36, color: MoColors.caramelDark),
            ),
            const SizedBox(height: MoSp.x4),
            Text('Aún no tienes tienda',
                style: MoType.display(19, weight: FontWeight.w600)),
            const SizedBox(height: MoSp.x2),
            Text(
              'Crea tu primera tienda para que tus vecinos puedan abrir tu link y pedirte por WhatsApp.',
              textAlign: TextAlign.center,
              style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
            ),
            const SizedBox(height: MoSp.x4),
            MoButton(
              label: 'Crear mi tienda',
              expand: false,
              onPressed: () => context.go('/onboarding/1'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Loaded extends ConsumerWidget {
  final OwnedStore store;
  const _Loaded({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(ownerDashboardProvider);
        await ref.read(ownerDashboardProvider.future);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
            MoSp.x4, MoSp.x4, MoSp.x4, MoSp.x6),
        children: [
          _Header(store: store),
          const SizedBox(height: MoSp.x4),
          Text('Hola, esta semana hornea:',
              style: MoType.display(22, weight: FontWeight.w600)),
          const SizedBox(height: MoSp.x4),
          // Until orders are wired, show honest empty KPIs.
          Row(children: [
            const Expanded(child: MoKpi(label: 'Pedidos', value: '0')),
            const SizedBox(width: MoSp.x2),
            Expanded(child: MoKpi(label: 'Ventas', value: clp(0))),
            const SizedBox(width: MoSp.x2),
            const Expanded(child: MoKpi(label: 'Visitas', value: '—')),
          ]),
          const SizedBox(height: MoSp.x5),
          Text('Pedidos pendientes',
              style: MoType.display(17, weight: FontWeight.w600)),
          const SizedBox(height: MoSp.x3),
          MoCard(
            padding: const EdgeInsets.all(MoSp.x4),
            child: Column(
              children: [
                const Icon(Icons.inbox_outlined,
                    size: 32, color: MoColors.inkMuted),
                const SizedBox(height: MoSp.x2),
                Text('Aún no tienes pedidos',
                    style: MoType.ui(13, weight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  'Cuando alguien presione "Pedir por WhatsApp" en tu tienda, te llegará el mensaje al ${store.whatsappPhone}.',
                  textAlign: TextAlign.center,
                  style: MoType.ui(11).copyWith(color: MoColors.inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: MoSp.x5),
          Text('Tu tienda',
              style: MoType.display(17, weight: FontWeight.w600)),
          const SizedBox(height: MoSp.x3),
          MoCard(
            padding: const EdgeInsets.all(MoSp.x4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('LINK PÚBLICO',
                    style: MoType.ui(9, weight: FontWeight.w700)
                        .copyWith(
                            color: MoColors.inkMuted, letterSpacing: 1.2)),
                const SizedBox(height: 4),
                Text('myoning.com/${store.slug}',
                    style: MoType.mono(14, weight: FontWeight.w700)),
                const SizedBox(height: MoSp.x3),
                Row(children: [
                  _Stat(label: 'Productos', value: '${store.productCount}'),
                  const SizedBox(width: MoSp.x4),
                  _Stat(
                    label: 'Leads del mes',
                    value: '${store.leadsUsed}/${store.leadsCap}',
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final OwnedStore store;
  const _Header({required this.store});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      MoAvatar(initials: initials(store.name), size: MoAvatarSize.medium),
      const SizedBox(width: MoSp.x3),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(store.name,
                style: MoType.ui(13, weight: FontWeight.w700)),
            Text('${store.leadsUsed}/${store.leadsCap} leads usados',
                style: MoType.ui(11).copyWith(color: MoColors.inkMuted)),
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

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(),
            style: MoType.ui(9, weight: FontWeight.w700)
                .copyWith(color: MoColors.inkMuted, letterSpacing: 1.2)),
        const SizedBox(height: 2),
        Text(value, style: MoType.display(17, weight: FontWeight.w700)),
      ],
    );
  }
}
