import 'package:flutter/material.dart';

import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../util/clp.dart';
import '../../widgets/mo_card.dart';
import '../../widgets/mo_kpi.dart';

class MetricsScreen extends StatefulWidget {
  const MetricsScreen({super.key});

  @override
  State<MetricsScreen> createState() => _MetricsScreenState();
}

class _MetricsScreenState extends State<MetricsScreen> {
  int periodIndex = 1;
  static const periods = ['7 días', '30 días', 'Mes', 'Año'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Métricas')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(MoSp.x4),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(periods.length, (i) {
                  final active = i == periodIndex;
                  return GestureDetector(
                    onTap: () => setState(() => periodIndex = i),
                    child: Container(
                      margin: const EdgeInsets.only(right: MoSp.x2),
                      padding: const EdgeInsets.symmetric(
                          horizontal: MoSp.x3, vertical: MoSp.x2),
                      decoration: BoxDecoration(
                        color: active ? MoColors.caramelSoft : MoColors.white,
                        border: Border.all(
                          color: active
                              ? MoColors.caramelDark
                              : MoColors.border,
                        ),
                        borderRadius: BorderRadius.circular(MoR.pill),
                      ),
                      child: Text(
                        periods[i],
                        style: MoType.ui(12,
                                weight: active
                                    ? FontWeight.w700
                                    : FontWeight.w500)
                            .copyWith(
                          color: active
                              ? MoColors.caramelDark
                              : MoColors.inkSoft,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: MoSp.x4),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: MoSp.x2,
              crossAxisSpacing: MoSp.x2,
              childAspectRatio: 1.5,
              children: [
                MoKpi(label: 'Pedidos', value: '34', delta: '+22%'),
                MoKpi(label: 'Ventas', value: clp(612000), delta: '+18%'),
                MoKpi(label: 'Ticket prom.', value: clp(18000), delta: '+3%'),
                MoKpi(
                    label: 'Cancelación',
                    value: '2%',
                    delta: '−1pp',
                    deltaPositive: true),
              ],
            ),
            const SizedBox(height: MoSp.x4),
            MoCard(
              padding: const EdgeInsets.all(MoSp.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('VENTAS DIARIAS',
                      style: MoType.ui(9, weight: FontWeight.w700)
                          .copyWith(
                              color: MoColors.inkMuted,
                              letterSpacing: 1.2)),
                  const SizedBox(height: MoSp.x2),
                  Text(clp(612000),
                      style:
                          MoType.display(22, weight: FontWeight.w700)),
                  const SizedBox(height: MoSp.x3),
                  SizedBox(
                    height: 140,
                    child: _BarsChart(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: MoSp.x4),
            MoCard(
              padding: const EdgeInsets.all(MoSp.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('TOP PRODUCTOS',
                      style: MoType.ui(9, weight: FontWeight.w700)
                          .copyWith(
                              color: MoColors.inkMuted,
                              letterSpacing: 1.2)),
                  const SizedBox(height: MoSp.x3),
                  _TopRow(label: 'Tres leches', proportion: 1.0, value: '14'),
                  const SizedBox(height: MoSp.x2),
                  _TopRow(label: 'Lemon pie', proportion: 0.78, value: '11'),
                  const SizedBox(height: MoSp.x2),
                  _TopRow(label: 'Galletas chip', proportion: 0.6, value: '9'),
                  const SizedBox(height: MoSp.x2),
                  _TopRow(label: 'Brownie', proportion: 0.32, value: '5'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarsChart extends StatelessWidget {
  static const heights = [
    0.45, 0.32, 0.55, 0.4, 0.7, 0.5, 0.6,
    0.42, 0.5, 0.65, 0.4, 0.55, 0.7, 0.6,
    0.5, 0.78, 0.6, 0.62, 0.7, 0.55, 0.5,
    0.65, 0.7, 0.85, 0.78, 0.92, 0.85, 1.0, 0.95, 0.88,
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, constraints) {
      final w = (constraints.maxWidth - heights.length * 2) / heights.length;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(heights.length, (i) {
          final last4 = i >= heights.length - 4;
          return Container(
            width: w,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            height: constraints.maxHeight * heights[i],
            decoration: BoxDecoration(
              color: MoColors.caramel
                  .withValues(alpha: last4 ? 1.0 : 0.55),
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }),
      );
    });
  }
}

class _TopRow extends StatelessWidget {
  final String label;
  final double proportion;
  final String value;

  const _TopRow({
    required this.label,
    required this.proportion,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: MoType.ui(13)),
            Text(value, style: MoType.ui(13, weight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: proportion,
            minHeight: 6,
            backgroundColor: MoColors.creamSoft,
            valueColor: AlwaysStoppedAnimation(MoColors.caramel),
          ),
        ),
      ],
    );
  }
}
