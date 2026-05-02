import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/typography.dart';

enum MoAvatarSize { small, medium, large }
enum MoAvatarKind { normal, flagged }

class MoAvatar extends StatelessWidget {
  final String initials;
  final MoAvatarSize size;
  final MoAvatarKind kind;

  const MoAvatar({
    super.key,
    required this.initials,
    this.size = MoAvatarSize.medium,
    this.kind = MoAvatarKind.normal,
  });

  double get _diameter {
    switch (size) {
      case MoAvatarSize.small:
        return 32;
      case MoAvatarSize.medium:
        return 40;
      case MoAvatarSize.large:
        return 48;
    }
  }

  double get _fontSize {
    switch (size) {
      case MoAvatarSize.small:
        return 11;
      case MoAvatarSize.medium:
        return 13;
      case MoAvatarSize.large:
        return 16;
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, ink) = kind == MoAvatarKind.flagged
        ? (MoColors.dangerBg, MoColors.dangerInk)
        : (MoColors.caramelSoft, MoColors.caramelDark);
    return Container(
      width: _diameter,
      height: _diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: MoType.display(_fontSize, weight: FontWeight.w700).copyWith(
          color: ink,
        ),
      ),
    );
  }
}
