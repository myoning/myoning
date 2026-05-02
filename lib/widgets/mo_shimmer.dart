import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';

/// Always fresh, never blank — building-block shimmer.
class MoShimmer {
  static Widget box({
    double width = double.infinity,
    double height = 16,
    double radius = 6,
  }) {
    return Shimmer.fromColors(
      baseColor: MoColors.creamSoft,
      highlightColor: MoColors.borderSoft,
      period: const Duration(milliseconds: 1400),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: MoColors.creamSoft,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }

  static Widget line({double width = 120, double height = 12}) {
    return box(width: width, height: height, radius: 4);
  }

  static Widget circle({double size = 40}) {
    return Shimmer.fromColors(
      baseColor: MoColors.creamSoft,
      highlightColor: MoColors.borderSoft,
      period: const Duration(milliseconds: 1400),
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: MoColors.creamSoft,
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  static Widget productCard() {
    return Container(
      decoration: BoxDecoration(
        color: MoColors.white,
        border: Border.all(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: box(
              width: double.infinity,
              height: double.infinity,
              radius: 0,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(MoSp.x3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                line(width: 120),
                const SizedBox(height: MoSp.x2),
                line(width: 70, height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget orderCard() {
    return Container(
      padding: const EdgeInsets.all(MoSp.x3),
      decoration: BoxDecoration(
        color: MoColors.white,
        border: Border.all(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Row(
        children: [
          circle(size: 40),
          const SizedBox(width: MoSp.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                line(width: 140),
                const SizedBox(height: MoSp.x2),
                line(width: 90, height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Discreet timestamp that fades to communicate "this view is from cache".
/// Lifecycle:
///   1. Mounted with `freshAt = null` → invisible.
///   2. Cached load resolves → set freshAt to the cache timestamp →
///      label appears as "actualizado hace 2m".
///   3. Background refresh resolves → call `dismiss()` to fade away.
class MoStaleHint extends StatelessWidget {
  final DateTime? cachedAt;
  final bool dismissed;

  const MoStaleHint({super.key, this.cachedAt, this.dismissed = false});

  String _fmt(Duration d) {
    if (d.inSeconds < 60) return 'hace pocos segundos';
    if (d.inMinutes < 60) return 'hace ${d.inMinutes}m';
    if (d.inHours < 24) return 'hace ${d.inHours}h';
    return 'hace ${d.inDays}d';
  }

  @override
  Widget build(BuildContext context) {
    final visible = cachedAt != null && !dismissed;
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 350),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: MoSp.x2,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: MoColors.creamSoft.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(MoR.pill),
        ),
        child: Text(
          cachedAt == null
              ? ''
              : 'actualizado ${_fmt(DateTime.now().difference(cachedAt!))}',
          style: TextStyle(
            fontSize: 9,
            color: MoColors.inkMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
