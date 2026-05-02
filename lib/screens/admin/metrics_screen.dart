import 'package:flutter/material.dart';

import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// Empty-state metrics. Once we wire real orders + visits we can fold
/// in KPIs and charts. For now: honest "no data yet" instead of mocks
/// pretending the user already has traction.
class MetricsScreen extends StatelessWidget {
  const MetricsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Métricas')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(MoSp.x6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.show_chart,
                    size: 36, color: MoColors.inkMuted),
                const SizedBox(height: MoSp.x3),
                Text('Aún no hay datos para mostrar',
                    style: MoType.display(17, weight: FontWeight.w600)),
                const SizedBox(height: MoSp.x2),
                Text(
                  'Cuando empieces a recibir pedidos, las métricas de la semana van a aparecer aquí.',
                  textAlign: TextAlign.center,
                  style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
