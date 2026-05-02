import 'package:flutter/material.dart';

import '../theme/colors.dart';

class MoStars extends StatelessWidget {
  final double rating;
  final double size;
  final int count;

  const MoStars({
    super.key,
    required this.rating,
    this.size = 14,
    this.count = 5,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (i) {
        final filled = rating >= i + 1;
        final half = !filled && rating > i && rating < i + 1;
        return Icon(
          half
              ? Icons.star_half
              : (filled ? Icons.star : Icons.star_border),
          size: size,
          color: filled || half ? MoColors.starGold : MoColors.border,
        );
      }),
    );
  }
}
