import 'package:flutter/material.dart';

import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';

/// Desktop admin background — a touch darker than `cream` so white cards lift.
const Color kDeskBg = Color(0xFFF0EEE9);

enum _DskVariant { primary, ghost, ghostSmall }

/// Dark "ink" button family used across the desktop admin. Distinct from the
/// caramel [MoButton] used for buyer/mobile CTAs — desktop primaries are ink.
class DskButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final _DskVariant _variant;

  const DskButton.primary(this.label, {super.key, this.onPressed, this.icon})
      : _variant = _DskVariant.primary;
  const DskButton.ghost(this.label, {super.key, this.onPressed, this.icon})
      : _variant = _DskVariant.ghost;
  const DskButton.ghostSmall(this.label, {super.key, this.onPressed, this.icon})
      : _variant = _DskVariant.ghostSmall;

  @override
  Widget build(BuildContext context) {
    final primary = _variant == _DskVariant.primary;
    final small = _variant == _DskVariant.ghostSmall;
    final radius = BorderRadius.circular(small ? MoR.sm : MoR.md);
    final fg = primary ? MoColors.white : MoColors.ink;

    return Material(
      color: primary
          ? MoColors.ink
          : (small ? Colors.transparent : MoColors.white),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onPressed,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: small ? 12 : 14,
            vertical: small ? 6 : 9,
          ),
          decoration: primary
              ? null
              : BoxDecoration(
                  border: Border.all(color: MoColors.border),
                  borderRadius: radius,
                ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: primary ? MoColors.white : MoColors.inkSoft),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: MoType.ui(small ? 11.5 : 12.5, weight: FontWeight.w600)
                    .copyWith(color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A pill filter/segment chip. Active = ink fill, inactive = bordered ghost.
class DskPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback? onTap;
  const DskPill(this.label, {super.key, this.active = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? MoColors.ink : Colors.transparent,
      shape: StadiumBorder(
        side: BorderSide(color: active ? MoColors.ink : MoColors.border),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          child: Text(
            label,
            style: MoType.ui(11.5, weight: FontWeight.w500)
                .copyWith(color: active ? MoColors.cream : MoColors.inkSoft),
          ),
        ),
      ),
    );
  }
}

/// White bordered card (no shadow) — the desktop surface primitive.
class DskCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  const DskCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? MoColors.white,
        border: Border.all(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: child,
    );
  }
}

/// Section heading in display (Fraunces) — used inside cards and rails.
class DskSectionTitle extends StatelessWidget {
  final String text;
  final double size;
  final Widget? trailing;
  const DskSectionTitle(this.text, {super.key, this.size = 17, this.trailing});

  @override
  Widget build(BuildContext context) {
    final title = Text(text, style: MoType.display(size, weight: FontWeight.w600));
    if (trailing == null) return title;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [title, trailing!],
    );
  }
}

/// Small uppercase eyebrow label (e.g. "BUENOS DÍAS, VERO", column headers).
class DskEyebrow extends StatelessWidget {
  final String text;
  final Color? color;
  const DskEyebrow(this.text, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: MoType.ui(11, weight: FontWeight.w700).copyWith(
        color: color ?? MoColors.caramel,
        letterSpacing: 1.4,
      ),
    );
  }
}

/// Standard horizontal padding for desktop content (32px) per the design.
const EdgeInsets kDeskPadX = EdgeInsets.symmetric(horizontal: MoSp.x7);

/// Slim caramel-soft notice prepended to admin sections that still render mock
/// content (no real backend data yet). A discreet ⓘ + a single line of es-CL
/// copy, sized so it sits above a screen's own header without crowding it.
class DskDemoBanner extends StatelessWidget {
  const DskDemoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(MoSp.x7, MoSp.x5, MoSp.x7, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: MoColors.caramelSoft,
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.info_outline, size: 15, color: MoColors.caramelDark),
          const SizedBox(width: MoSp.x2),
          Flexible(
            child: Text(
              'Datos de demostración — esta sección aún no tiene datos reales',
              style: MoType.ui(12, weight: FontWeight.w600)
                  .copyWith(color: MoColors.caramelDark),
            ),
          ),
        ],
      ),
    );
  }
}

/// Friendly empty state shown across the owner sections when the signed-in
/// owner hasn't created a store yet. Keeps the desktop look (centered, display
/// heading) and offers a single CTA that's wired to [onCreate] — today a
/// [dskSoon], later the onboarding flow.
class DskNoStore extends StatelessWidget {
  final VoidCallback? onCreate;
  const DskNoStore({super.key, this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MoSp.x7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.storefront_outlined,
                size: 44, color: MoColors.inkMuted),
            const SizedBox(height: MoSp.x3),
            Text('Aún no tienes tienda',
                style: MoType.display(22, weight: FontWeight.w600)),
            const SizedBox(height: MoSp.x1),
            Text(
              'Crea tu tienda para empezar a cargar productos y recibir pedidos '
              'de tu edificio.',
              textAlign: TextAlign.center,
              style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
            ),
            const SizedBox(height: MoSp.x4),
            DskButton.primary('Crear mi tienda',
                onPressed: onCreate ??
                    () => dskSoon(context, 'Crear tu tienda — próximamente')),
          ],
        ),
      ),
    );
  }
}

/// Shared "not yet wired" feedback for desktop-admin controls. Shows a short
/// floating snackbar so no interactive control reads as a dead click. Requires
/// a [Scaffold] ancestor — true everywhere inside [DesktopAdminShell].
void dskSoon(BuildContext context, [String msg = 'Próximamente']) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ));
}
