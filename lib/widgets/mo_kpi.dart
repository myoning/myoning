import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import 'mo_card.dart';

class MoKpi extends StatelessWidget {
  final String label;
  final String value;
  final String? delta;
  final bool deltaPositive;

  const MoKpi({
    super.key,
    required this.label,
    required this.value,
    this.delta,
    this.deltaPositive = true,
  });

  @override
  Widget build(BuildContext context) {
    return MoCard(
      padding: const EdgeInsets.all(MoSp.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: MoType.ui(9, weight: FontWeight.w700).copyWith(
              color: MoColors.inkMuted,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: MoSp.x2),
          Text(
            value,
            style: MoType.display(22, weight: FontWeight.w700).copyWith(
              color: MoColors.ink,
            ),
          ),
          if (delta != null) ...[
            const SizedBox(height: 2),
            Text(
              delta!,
              style: MoType.ui(9, weight: FontWeight.w600).copyWith(
                color: deltaPositive
                    ? MoColors.successInk
                    : MoColors.dangerInk,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
