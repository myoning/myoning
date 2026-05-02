import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/spacing.dart';
import 'mo_shimmer.dart';

class MoProductImage extends StatelessWidget {
  final String? url;
  final List<Color>? gradient;
  final double size;
  final BorderRadius? borderRadius;

  const MoProductImage({
    super.key,
    this.url,
    this.gradient,
    this.size = 56,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(MoR.sm);

    if (url != null && url!.isNotEmpty) {
      return ClipRRect(
        borderRadius: radius,
        child: CachedNetworkImage(
          imageUrl: url!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, _) => MoShimmer.box(width: size, height: size),
          errorWidget: (_, _, _) => _gradientFallback(radius),
        ),
      );
    }
    return _gradientFallback(radius);
  }

  Widget _gradientFallback(BorderRadius radius) {
    final colors = gradient ??
        const [Color(0xFF6B4226), Color(0xFF3E2615)];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: radius,
      ),
    );
  }
}

class MoProductImageLarge extends StatelessWidget {
  final String? url;
  final List<Color>? gradient;
  final double aspectRatio;

  const MoProductImageLarge({
    super.key,
    this.url,
    this.gradient,
    this.aspectRatio = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) => MoProductImage(
          url: url,
          gradient: gradient,
          size: constraints.maxWidth,
          borderRadius: BorderRadius.circular(MoR.md),
        ),
      ),
    );
  }
}

class MoProductImageGrid extends StatelessWidget {
  final String? url;
  final List<Color>? gradient;

  const MoProductImageGrid({super.key, this.url, this.gradient});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) => MoProductImage(
          url: url,
          gradient: gradient,
          size: constraints.maxWidth,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(MoR.md),
          ),
        ),
      ),
    );
  }
}
