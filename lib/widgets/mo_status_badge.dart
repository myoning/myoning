import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

enum MoStatus { available, lowstock, soldout, oncommission, hidden, paused }

class MoStatusBadge extends StatelessWidget {
  final MoStatus status;
  final String? label;

  const MoStatusBadge({super.key, required this.status, this.label});

  (Color, Color, String) _resolve() {
    switch (status) {
      case MoStatus.available:
        return (MoColors.successBg, MoColors.successInk, 'Disponible');
      case MoStatus.lowstock:
        return (MoColors.warnBg, MoColors.warnInk, label ?? 'Quedan pocos');
      case MoStatus.soldout:
        return (MoColors.warnBg, MoColors.warnInk, 'Agotado');
      case MoStatus.oncommission:
        return (MoColors.caramelSoft, MoColors.caramelDark, 'Por encargo');
      case MoStatus.hidden:
        return (MoColors.borderSoft, MoColors.inkMuted, 'Oculto');
      case MoStatus.paused:
        return (MoColors.dangerBg, MoColors.dangerInk, 'En pausa');
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, ink, defaultLabel) = _resolve();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: MoSp.x2, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(MoR.pill),
      ),
      child: Text(
        label ?? defaultLabel,
        style: MoType.ui(9, weight: FontWeight.w700).copyWith(
          color: ink,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
