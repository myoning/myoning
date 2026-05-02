import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';

class MoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color background;
  final Color borderColor;
  final BorderRadiusGeometry? borderRadius;
  final VoidCallback? onTap;

  const MoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(MoSp.x3),
    this.background = MoColors.white,
    this.borderColor = MoColors.border,
    this.borderRadius,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(MoR.md);
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: borderColor),
        borderRadius: radius,
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      borderRadius: radius is BorderRadius ? radius : null,
      child: InkWell(
        borderRadius: radius is BorderRadius ? radius : null,
        onTap: onTap,
        child: content,
      ),
    );
  }
}
