import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/owned_store.dart';
import '../../../services/owner_api.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import 'desktop_kit.dart';

/// Desktop admin — "Ajustes" screen (Entrega 5).
///
/// Loads the owner's first store from [ownerDashboardProvider] and renders an
/// editable settings form: the gradient plan card up top (real usage), then the
/// store data and appearance cards (name, slug, description, city, building,
/// WhatsApp, emoji, background color), an anti-abuse card and a danger zone.
/// "Guardar cambios" patches the store via [OwnerApi.updateStore] and
/// invalidates [ownerDashboardProvider]. "Subir a Pro" + the danger zone stay
/// as [dskSoon] until those flows exist.
///
/// The surrounding [DesktopAdminShell] supplies the sidebar and the scrollable
/// work area; this widget is just the scrollable content.
class DesktopAjustesScreen extends ConsumerWidget {
  const DesktopAjustesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dash = ref.watch(ownerDashboardProvider);
    return dash.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const DskNoStore(),
      data: (d) {
        final store = d?.firstStore;
        if (store == null) return const DskNoStore();
        // Key by id so the form re-initializes if the active store changes.
        return _AjustesBody(key: ValueKey(store.id), store: store);
      },
    );
  }
}

class _AjustesBody extends ConsumerStatefulWidget {
  final OwnedStore store;
  const _AjustesBody({super.key, required this.store});

  @override
  ConsumerState<_AjustesBody> createState() => _AjustesBodyState();
}

class _AjustesBodyState extends ConsumerState<_AjustesBody> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _city;
  late final TextEditingController _building;
  late final TextEditingController _whatsapp;
  late final TextEditingController _emoji;
  late Color _bgColor;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = widget.store;
    _name = TextEditingController(text: s.name);
    _description = TextEditingController(text: s.description ?? '');
    _city = TextEditingController(text: s.city ?? '');
    _building = TextEditingController(text: s.building ?? '');
    _whatsapp = TextEditingController(text: s.whatsappPhone);
    _emoji = TextEditingController(text: s.emoji);
    _bgColor = s.bgColor;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _city.dispose();
    _building.dispose();
    _whatsapp.dispose();
    _emoji.dispose();
    super.dispose();
  }

  String _hex(Color c) {
    final argb = c.toARGB32();
    final rgb = (argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return '#${rgb.toUpperCase()}';
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      _toast('La tienda necesita un nombre');
      return;
    }
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final emoji = _emoji.text.trim();
    final result = await ref.read(ownerApiProvider).updateStore(
      widget.store.id,
      {
        'name': name,
        'description': _description.text.trim(),
        'city': _city.text.trim(),
        'building': _building.text.trim(),
        'whatsapp_phone': _whatsapp.text.trim(),
        'emoji': emoji.isEmpty ? '🏪' : emoji,
        'bg_color': _hex(_bgColor),
      },
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (result.error != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('No se pudo guardar: ${result.error}'),
          behavior: SnackBarBehavior.floating,
        ));
      return;
    }
    ref.invalidate(ownerDashboardProvider);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text('Guardado'),
        behavior: SnackBarBehavior.floating,
      ));
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
      ));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(saving: _saving, onSave: _saving ? null : _save),
          Padding(
            padding: const EdgeInsets.fromLTRB(MoSp.x7, 0, MoSp.x7, MoSp.x7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PlanCard(store: widget.store),
                const SizedBox(height: MoR.lg),
                _StoreDataCard(
                  slug: widget.store.slug,
                  name: _name,
                  description: _description,
                  city: _city,
                  building: _building,
                  whatsapp: _whatsapp,
                ),
                const SizedBox(height: MoR.lg),
                _AppearanceCard(
                  emoji: _emoji,
                  selected: _bgColor,
                  onPick: (c) => setState(() => _bgColor = c),
                ),
                const SizedBox(height: MoR.lg),
                const _AntiAbuseCard(),
                const SizedBox(height: MoR.lg),
                const _DangerZoneCard(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Header ──────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final bool saving;
  final VoidCallback? onSave;
  const _Header({required this.saving, required this.onSave});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoSp.x7, MoSp.x6, MoSp.x7, MoSp.x4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child:
                Text('Ajustes', style: MoType.display(28, weight: FontWeight.w600)),
          ),
          const SizedBox(width: MoSp.x4),
          saving
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : DskButton.primary('Guardar cambios', onPressed: onSave),
        ],
      ),
    );
  }
}

// ─── Plan card (caramel gradient) ────────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final OwnedStore store;
  const _PlanCard({required this.store});

  @override
  Widget build(BuildContext context) {
    final used = store.leadsUsed;
    final cap = store.leadsCap <= 0 ? 1 : store.leadsCap;
    return Container(
      padding: const EdgeInsets.all(MoSp.x6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [MoColors.caramel, MoColors.caramelDark],
        ),
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'TU PLAN',
                  style: MoType.ui(11, weight: FontWeight.w700).copyWith(
                    color: MoColors.white.withValues(alpha: 0.85),
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: MoSp.x1),
                Text(
                  'Plan Tiendita',
                  style: MoType.display(24, weight: FontWeight.w600)
                      .copyWith(color: MoColors.white),
                ),
                const SizedBox(height: MoSp.x1),
                Text(
                  '$used/$cap pedidos usados este mes',
                  style: MoType.ui(13).copyWith(
                    color: MoColors.white.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: MoSp.x3),
                // Usage bar.
                SizedBox(
                  width: 280,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(MoR.pill),
                    child: LinearProgressIndicator(
                      value: (used / cap).clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: MoColors.white.withValues(alpha: 0.25),
                      valueColor:
                          const AlwaysStoppedAnimation(MoColors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: MoSp.x6),
          // On-gradient button: white fill, ink label.
          _OnGradientButton('Cambiar plan',
              onPressed: () => dskSoon(context, 'Cambiar plan — próximamente')),
        ],
      ),
    );
  }
}

/// White button used on top of the caramel gradient (the ink [DskButton] would
/// disappear against it).
class _OnGradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const _OnGradientButton(this.label, {this.onPressed});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(MoR.md);
    return Material(
      color: MoColors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            label,
            style: MoType.ui(12.5, weight: FontWeight.w600)
                .copyWith(color: MoColors.caramelDark),
          ),
        ),
      ),
    );
  }
}

// ─── Store data ──────────────────────────────────────────────────────────────

class _StoreDataCard extends StatelessWidget {
  final String slug;
  final TextEditingController name;
  final TextEditingController description;
  final TextEditingController city;
  final TextEditingController building;
  final TextEditingController whatsapp;
  const _StoreDataCard({
    required this.slug,
    required this.name,
    required this.description,
    required this.city,
    required this.building,
    required this.whatsapp,
  });

  @override
  Widget build(BuildContext context) {
    return DskCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const DskSectionTitle('Datos de la tienda'),
          const SizedBox(height: MoSp.x4),
          _Field(label: 'Nombre', controller: name),
          const SizedBox(height: MoSp.x4),
          _SlugField(slug: slug),
          const SizedBox(height: MoSp.x4),
          _Field(
            label: 'Descripción',
            controller: description,
            maxLines: 2,
          ),
          const SizedBox(height: MoSp.x4),
          _Field(label: 'Ciudad', controller: city),
          const SizedBox(height: MoSp.x4),
          _Field(label: 'Edificio', controller: building),
          const SizedBox(height: MoSp.x4),
          _Field(label: 'WhatsApp', controller: whatsapp),
        ],
      ),
    );
  }
}

/// A labelled, editable text field laid out like the design's input rows.
class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final int maxLines;
  const _Field({
    required this.label,
    required this.controller,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          style: MoType.ui(10, weight: FontWeight.w700).copyWith(
            color: MoColors.inkMuted,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: MoType.ui(13).copyWith(color: MoColors.ink),
          cursorColor: MoColors.caramel,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: MoColors.cream,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(MoR.md),
              borderSide: const BorderSide(color: MoColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(MoR.md),
              borderSide: const BorderSide(color: MoColors.caramel),
            ),
          ),
        ),
      ],
    );
  }
}

/// The slug field, rendered in mono with a fixed "myoning.com/" prefix. Slug
/// changes aren't supported here (the public URL is fixed once created).
class _SlugField extends StatelessWidget {
  final String slug;
  const _SlugField({required this.slug});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'DIRECCIÓN DE TU TIENDA',
          style: MoType.ui(10, weight: FontWeight.w700).copyWith(
            color: MoColors.inkMuted,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: MoColors.cream,
            border: Border.all(color: MoColors.border),
            borderRadius: BorderRadius.circular(MoR.md),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'myoning.com/',
                style: MoType.mono(13).copyWith(color: MoColors.inkMuted),
              ),
              Flexible(
                child: Text(
                  slug,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MoType.mono(13, weight: FontWeight.w700)
                      .copyWith(color: MoColors.ink),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Appearance ──────────────────────────────────────────────────────────────

class _AppearanceCard extends StatelessWidget {
  final TextEditingController emoji;
  final Color selected;
  final ValueChanged<Color> onPick;
  const _AppearanceCard({
    required this.emoji,
    required this.selected,
    required this.onPick,
  });

  static const _bgSwatches = <Color>[
    MoColors.caramelSoft,
    MoColors.cream,
    MoColors.creamSoft,
    Color(0xFFE9F0EA),
    Color(0xFFEAE6F0),
    Color(0xFFF0E6E6),
  ];

  static const _statusPalette = <({Color bg, Color ink, String label})>[
    (bg: MoColors.successBg, ink: MoColors.successInk, label: 'Disponible'),
    (bg: MoColors.caramelSoft, ink: MoColors.caramelDark, label: 'Por encargo'),
    (bg: MoColors.warnBg, ink: MoColors.warnInk, label: 'Últimas'),
    (bg: MoColors.dangerBg, ink: MoColors.dangerInk, label: 'Agotado'),
  ];

  @override
  Widget build(BuildContext context) {
    // Include the store's current color even if it isn't one of the presets,
    // so the selection ring always has something to land on.
    final swatches = <Color>[
      if (!_bgSwatches.any((c) => c.toARGB32() == selected.toARGB32()))
        selected,
      ..._bgSwatches,
    ];
    return DskCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const DskSectionTitle('Apariencia'),
          const SizedBox(height: MoSp.x4),
          // Background color swatches.
          _SubLabel('Color de fondo'),
          const SizedBox(height: MoSp.x2),
          Wrap(
            spacing: MoSp.x2,
            runSpacing: MoSp.x2,
            children: [
              for (final c in swatches)
                _Swatch(
                  color: c,
                  selected: c.toARGB32() == selected.toARGB32(),
                  onTap: () => onPick(c),
                ),
            ],
          ),
          const SizedBox(height: MoSp.x5),
          // Emoji picker — editable text field constrained to a single glyph.
          _SubLabel('Emoji de tu tienda'),
          const SizedBox(height: MoSp.x2),
          Row(
            children: [
              SizedBox(
                width: 52,
                height: 52,
                child: TextField(
                  controller: emoji,
                  maxLength: 2,
                  textAlign: TextAlign.center,
                  style: MoType.ui(24),
                  cursorColor: MoColors.caramel,
                  decoration: InputDecoration(
                    counterText: '',
                    isDense: true,
                    filled: true,
                    fillColor: MoColors.cream,
                    contentPadding: EdgeInsets.zero,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(MoR.md),
                      borderSide: const BorderSide(color: MoColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(MoR.md),
                      borderSide: const BorderSide(color: MoColors.caramel),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: MoSp.x3),
              Flexible(
                child: Text(
                  'Aparece junto al nombre de tu tienda.',
                  style: MoType.ui(11.5).copyWith(color: MoColors.inkMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: MoSp.x5),
          // Status palette preview.
          _SubLabel('Paleta de estados'),
          const SizedBox(height: MoSp.x2),
          Wrap(
            spacing: MoSp.x2,
            runSpacing: MoSp.x2,
            children: [
              for (final s in _statusPalette)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: s.bg,
                    borderRadius: BorderRadius.circular(MoR.pill),
                  ),
                  child: Text(
                    s.label,
                    style: MoType.ui(11, weight: FontWeight.w700)
                        .copyWith(color: s.ink),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SubLabel extends StatelessWidget {
  final String text;
  const _SubLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: MoType.ui(10, weight: FontWeight.w700).copyWith(
        color: MoColors.inkMuted,
        letterSpacing: 1.0,
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _Swatch({
    required this.color,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? MoColors.ink : MoColors.border,
            width: selected ? 2 : 1,
          ),
        ),
      ),
    );
  }
}

// ─── Anti-abuse ──────────────────────────────────────────────────────────────

class _Blocked {
  final String who;
  final String detail;
  const _Blocked(this.who, this.detail);
}

class _AntiAbuseCard extends StatelessWidget {
  const _AntiAbuseCard();

  static const _blocked = <_Blocked>[
    _Blocked('Pedido fantasma · Torre C 1502', 'Bloqueado el 12 may 2026'),
    _Blocked('190.45.221.13', 'IP bloqueada el 03 may 2026'),
    _Blocked('+56 9 8888 0000', 'No-show repetido · 28 abr 2026'),
  ];

  @override
  Widget build(BuildContext context) {
    return DskCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const DskSectionTitle('Anti-abuso'),
          const SizedBox(height: MoSp.x1),
          Text(
            'Clientes e IPs que bloqueaste manualmente.',
            style: MoType.ui(12.5).copyWith(color: MoColors.inkSoft),
          ),
          const SizedBox(height: MoSp.x4),
          for (var i = 0; i < _blocked.length; i++) ...[
            if (i > 0)
              const Divider(height: MoSp.x5, color: MoColors.borderSoft),
            _BlockedRow(_blocked[i]),
          ],
        ],
      ),
    );
  }
}

class _BlockedRow extends StatelessWidget {
  final _Blocked item;
  const _BlockedRow(this.item);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.who,
                  style: MoType.ui(13, weight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(item.detail,
                  style: MoType.ui(11.5).copyWith(color: MoColors.inkMuted)),
            ],
          ),
        ),
        const SizedBox(width: MoSp.x3),
        DskButton.ghostSmall('Desbloquear',
            onPressed: () => dskSoon(context, 'Desbloquear — próximamente')),
      ],
    );
  }
}

// ─── Danger zone ─────────────────────────────────────────────────────────────

class _DangerZoneCard extends StatelessWidget {
  const _DangerZoneCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MoColors.dangerBg,
        border: Border.all(color: MoColors.dangerInk),
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Zona de peligro',
            style: MoType.display(17, weight: FontWeight.w600)
                .copyWith(color: MoColors.dangerInk),
          ),
          const SizedBox(height: MoSp.x1),
          Text(
            'Estas acciones afectan a toda tu tienda. Te pediremos confirmación.',
            style: MoType.ui(12.5).copyWith(color: MoColors.dangerInk),
          ),
          const SizedBox(height: MoSp.x4),
          Wrap(
            spacing: MoSp.x3,
            runSpacing: MoSp.x3,
            children: [
              _DangerButton('Pausar tienda',
                  onPressed: () => dskSoon(context, 'Pausar tienda — próximamente')),
              _DangerButton('Cerrar tienda',
                  onPressed: () => dskSoon(context, 'Cerrar tienda — próximamente')),
              _DangerButton('Eliminar cuenta',
                  onPressed: () => dskSoon(context, 'Eliminar cuenta — próximamente')),
            ],
          ),
        ],
      ),
    );
  }
}

/// White-backed ghost button with danger-ink label/border for destructive
/// actions. Mirrors [DskButton.ghost] geometry but recolours for the danger
/// zone (the stock ghost only offers ink text).
class _DangerButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const _DangerButton(this.label, {this.onPressed});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(MoR.md);
    return Material(
      color: MoColors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            border: Border.all(color: MoColors.dangerInk),
            borderRadius: radius,
          ),
          child: Text(
            label,
            style: MoType.ui(12.5, weight: FontWeight.w600)
                .copyWith(color: MoColors.dangerInk),
          ),
        ),
      ),
    );
  }
}
