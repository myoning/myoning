import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/owner_api.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/mo_button.dart';

/// Stub onboarding for the beta — collects local-only state.
/// Real auth + backend persistence comes later.
class OnboardingDraft {
  String storeName = '';
  String slug = '';
  String emoji = '🍰';
  Color bgColor = MoColors.caramelSoft;
  String firstProductName = '';
  String firstProductPrice = '';
}

final onboardingDraftProvider = Provider<OnboardingDraft>((_) => OnboardingDraft());

class OnboardingScreen extends ConsumerStatefulWidget {
  final int step;
  const OnboardingScreen({super.key, required this.step});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

enum _SlugStatus { idle, checking, available, taken, invalid }

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final TextEditingController nameCtl;
  late final TextEditingController slugCtl;
  late final TextEditingController productNameCtl;
  late final TextEditingController productPriceCtl;
  bool _publishing = false;
  String? _publishError;

  Timer? _slugDebounce;
  _SlugStatus _slugStatus = _SlugStatus.idle;

  @override
  void initState() {
    super.initState();
    final d = ref.read(onboardingDraftProvider);
    nameCtl = TextEditingController(text: d.storeName);
    slugCtl = TextEditingController(text: d.slug);
    productNameCtl = TextEditingController(text: d.firstProductName);
    productPriceCtl = TextEditingController(text: d.firstProductPrice);
  }

  @override
  void dispose() {
    _slugDebounce?.cancel();
    nameCtl.dispose();
    slugCtl.dispose();
    productNameCtl.dispose();
    productPriceCtl.dispose();
    super.dispose();
  }

  void _onSlugChanged(String value) {
    final draft = ref.read(onboardingDraftProvider);
    draft.slug = value;
    _slugDebounce?.cancel();

    if (value.isEmpty) {
      setState(() => _slugStatus = _SlugStatus.idle);
      return;
    }

    final pattern = RegExp(r'^[a-z0-9][a-z0-9-]*[a-z0-9]$');
    if (value.length < 2 || value.length > 64 || !pattern.hasMatch(value)) {
      setState(() => _slugStatus = _SlugStatus.invalid);
      return;
    }

    setState(() => _slugStatus = _SlugStatus.checking);
    _slugDebounce = Timer(const Duration(milliseconds: 350), () async {
      final captured = value;
      try {
        final available =
            await ref.read(ownerApiProvider).slugAvailable(captured);
        if (!mounted) return;
        if (slugCtl.text != captured) return; // user kept typing
        setState(() {
          _slugStatus =
              available ? _SlugStatus.available : _SlugStatus.taken;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() => _slugStatus = _SlugStatus.idle);
      }
    });
  }

  String _slugify(String name) {
    return name
        .toLowerCase()
        .replaceAll(RegExp(r'[áàä]'), 'a')
        .replaceAll(RegExp(r'[éèë]'), 'e')
        .replaceAll(RegExp(r'[íìï]'), 'i')
        .replaceAll(RegExp(r'[óòö]'), 'o')
        .replaceAll(RegExp(r'[úùü]'), 'u')
        .replaceAll(RegExp(r'ñ'), 'n')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.read(onboardingDraftProvider);

    // Owner already has a store → don't let them create a duplicate
    // by mistake. Drop them at the admin instead.
    final dashboard = ref.watch(ownerDashboardProvider).valueOrNull;
    if (widget.step == 1 && dashboard?.hasStore == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/admin');
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    return Scaffold(
      appBar: AppBar(
        leading: widget.step > 1
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.go('/onboarding/${widget.step - 1}'),
              )
            : IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => context.go('/'),
              ),
        title: Text('Paso ${widget.step} de 4'),
        actions: [
          TextButton(
            onPressed: () => context.go('/admin'),
            child: const Text('Saltar'),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(MoSp.x4),
          child: switch (widget.step) {
            1 => _step1(draft),
            2 => _step2(draft),
            3 => _step3(draft),
            4 => _step4(draft),
            _ => _step1(draft),
          },
        ),
      ),
    );
  }

  Widget _step1(OnboardingDraft draft) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Empezamos!\n¿Cómo se llama tu tienda?',
            style: MoType.display(22, weight: FontWeight.w600)),
        const SizedBox(height: MoSp.x5),
        TextField(
          controller: nameCtl,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Las tortas de Vero',
          ),
          onChanged: (v) {
            draft.storeName = v;
            final auto = _slugify(v);
            slugCtl.text = auto;
            _onSlugChanged(auto);
          },
        ),
        const SizedBox(height: MoSp.x3),
        Text('Tu link público',
            style: MoType.ui(11, weight: FontWeight.w600)
                .copyWith(color: MoColors.inkSoft)),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: MoSp.x3, vertical: MoSp.x3),
          decoration: BoxDecoration(
            color: MoColors.creamSoft,
            borderRadius: BorderRadius.circular(MoR.md),
            border: Border.all(
              color: switch (_slugStatus) {
                _SlugStatus.taken || _SlugStatus.invalid =>
                  MoColors.dangerInk,
                _SlugStatus.available => MoColors.successInk,
                _ => Colors.transparent,
              },
              width: 1.5,
            ),
          ),
          child: Row(children: [
            Text('myoning.com/',
                style: MoType.mono(13)
                    .copyWith(color: MoColors.inkMuted)),
            Expanded(
              child: TextField(
                controller: slugCtl,
                style: MoType.mono(13, weight: FontWeight.w700),
                decoration: const InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
                onChanged: _onSlugChanged,
              ),
            ),
            _slugStatusIndicator(),
          ]),
        ),
        const SizedBox(height: 6),
        Text(_slugHelpText(),
            style: MoType.ui(11).copyWith(
              color: switch (_slugStatus) {
                _SlugStatus.taken || _SlugStatus.invalid =>
                  MoColors.dangerInk,
                _SlugStatus.available => MoColors.successInk,
                _ => MoColors.inkMuted,
              },
            )),
        const Spacer(),
        MoButton(
          label: 'Siguiente',
          expand: true,
          onPressed:
              nameCtl.text.trim().isEmpty || _slugStatus != _SlugStatus.available
                  ? null
                  : () => context.go('/onboarding/2'),
        ),
      ],
    );
  }

  Widget _slugStatusIndicator() {
    switch (_slugStatus) {
      case _SlugStatus.checking:
        return const SizedBox(
          width: 16, height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        );
      case _SlugStatus.available:
        return const Icon(Icons.check_circle,
            size: 18, color: MoColors.successInk);
      case _SlugStatus.taken:
      case _SlugStatus.invalid:
        return const Icon(Icons.error_outline,
            size: 18, color: MoColors.dangerInk);
      case _SlugStatus.idle:
        return const SizedBox.shrink();
    }
  }

  String _slugHelpText() {
    switch (_slugStatus) {
      case _SlugStatus.idle:
        return 'Letras minúsculas, números y guiones. Ej: las-tortas-de-vero.';
      case _SlugStatus.checking:
        return 'Verificando disponibilidad...';
      case _SlugStatus.available:
        return '¡Disponible! Tu link va a ser myoning.com/${slugCtl.text}.';
      case _SlugStatus.taken:
        return 'Ese link ya está en uso. Prueba con otro.';
      case _SlugStatus.invalid:
        return 'Sólo letras minúsculas, números y guiones. Mínimo 2 caracteres.';
    }
  }

  Widget _step2(OnboardingDraft draft) {
    final emojis = ['🧁', '🍰', '🥖', '🌮', '💇', '🪡', '🎨', '☕', '🍕', '🍫'];
    final colors = [
      MoColors.caramelSoft,
      const Color(0xFFE8C547),
      const Color(0xFFE8B4D2),
      const Color(0xFFA9CDB1),
      const Color(0xFFB6C8E0),
      const Color(0xFFEAD9C9),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Elige una emoji y un color',
            style: MoType.display(22, weight: FontWeight.w600)),
        const SizedBox(height: MoSp.x4),
        Container(
          padding: const EdgeInsets.all(MoSp.x4),
          decoration: BoxDecoration(
            color: draft.bgColor,
            borderRadius: BorderRadius.circular(MoR.md),
          ),
          child: Row(children: [
            Text(draft.emoji, style: const TextStyle(fontSize: 36)),
            const SizedBox(width: MoSp.x3),
            Expanded(
              child: Text(
                draft.storeName.isEmpty ? 'Mi tienda' : draft.storeName,
                style: MoType.display(19, weight: FontWeight.w600),
              ),
            ),
          ]),
        ),
        const SizedBox(height: MoSp.x4),
        Text('EMOJI',
            style: MoType.ui(9, weight: FontWeight.w700)
                .copyWith(color: MoColors.inkMuted, letterSpacing: 1.2)),
        const SizedBox(height: MoSp.x2),
        Wrap(
          spacing: MoSp.x2,
          runSpacing: MoSp.x2,
          children: emojis.map((e) {
            final selected = e == draft.emoji;
            return GestureDetector(
              onTap: () => setState(() => draft.emoji = e),
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: MoColors.white,
                  border: Border.all(
                    color:
                        selected ? MoColors.caramelDark : MoColors.border,
                    width: selected ? 1.5 : 1,
                  ),
                  borderRadius: BorderRadius.circular(MoR.md),
                ),
                child: Text(e, style: const TextStyle(fontSize: 24)),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: MoSp.x4),
        Text('COLOR',
            style: MoType.ui(9, weight: FontWeight.w700)
                .copyWith(color: MoColors.inkMuted, letterSpacing: 1.2)),
        const SizedBox(height: MoSp.x2),
        Wrap(
          spacing: MoSp.x2,
          runSpacing: MoSp.x2,
          children: colors.map((c) {
            final selected = c.toARGB32() == draft.bgColor.toARGB32();
            return GestureDetector(
              onTap: () => setState(() => draft.bgColor = c),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? MoColors.ink : MoColors.border,
                    width: selected ? 2 : 1,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const Spacer(),
        MoButton(
          label: 'Siguiente',
          expand: true,
          onPressed: () => context.go('/onboarding/3'),
        ),
      ],
    );
  }

  String _humanError(Object? e) {
    switch (e) {
      case 'invalid':
        return 'Faltan datos o el slug ya está en uso. Intenta con otro link.';
      case 'unauthorized':
        return 'Tu sesión expiró. Vuelve a entrar.';
      default:
        return 'No pudimos publicar la tienda. Inténtalo de nuevo.';
    }
  }

  Future<void> _publish(OnboardingDraft draft) async {
    setState(() {
      _publishing = true;
      _publishError = null;
    });
    final api = ref.read(ownerApiProvider);
    final result = await api.createStore(CreateStorePayload(
      slug: draft.slug,
      name: draft.storeName,
      emoji: draft.emoji,
      bgColor: '#${draft.bgColor.toARGB32().toRadixString(16).substring(2).toUpperCase()}',
    ));
    if (!mounted) return;

    if (result.error != null) {
      setState(() {
        _publishing = false;
        _publishError = _humanError(result.error);
      });
      return;
    }

    final storeId = result.store?.id;
    final productName = productNameCtl.text.trim();
    final priceStr = productPriceCtl.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
    if (storeId != null && productName.isNotEmpty && priceStr.isNotEmpty) {
      await api.createProduct(
        storeId,
        CreateProductPayload(
          name: productName,
          price: int.parse(priceStr),
        ),
      );
    }
    draft.firstProductName = productName;
    draft.firstProductPrice = priceStr;

    // Refresh the owner dashboard so the admin reflects the new store
    // immediately when "Ir al panel" is pressed in step 4.
    ref.invalidate(ownerDashboardProvider);

    if (!mounted) return;
    setState(() => _publishing = false);
    context.go('/onboarding/4');
  }

  Widget _step3(OnboardingDraft draft) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Tu primer producto',
            style: MoType.display(22, weight: FontWeight.w600)),
        const SizedBox(height: MoSp.x2),
        Text('Puedes agregar más después.',
            style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
        const SizedBox(height: MoSp.x5),
        TextField(
          controller: productNameCtl,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Nombre del producto',
            hintText: 'Tres leches de chocolate',
          ),
          onChanged: (v) => draft.firstProductName = v,
        ),
        const SizedBox(height: MoSp.x3),
        TextField(
          controller: productPriceCtl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Precio (CLP)',
            hintText: '18000',
          ),
          onChanged: (v) => draft.firstProductPrice = v,
        ),
        if (_publishError != null) ...[
          const SizedBox(height: MoSp.x3),
          Container(
            padding: const EdgeInsets.all(MoSp.x3),
            decoration: BoxDecoration(
              color: MoColors.dangerBg,
              borderRadius: BorderRadius.circular(MoR.md),
            ),
            child: Text(_publishError!,
                style: MoType.ui(12)
                    .copyWith(color: MoColors.dangerInk)),
          ),
        ],
        const Spacer(),
        MoButton(
          label: _publishing ? 'Publicando…' : 'Publicar tienda',
          expand: true,
          onPressed: _publishing || productNameCtl.text.trim().isEmpty
              ? null
              : () => _publish(draft),
        ),
      ],
    );
  }

  Widget _step4(OnboardingDraft draft) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: MoColors.successBg,
            ),
            child: const Icon(Icons.check, size: 40, color: MoColors.successInk),
          ),
        ),
        const SizedBox(height: MoSp.x4),
        Text('Tu tienda está lista',
            textAlign: TextAlign.center,
            style: MoType.display(26, weight: FontWeight.w700)),
        const SizedBox(height: MoSp.x4),
        Container(
          padding: const EdgeInsets.all(MoSp.x4),
          decoration: BoxDecoration(
            color: MoColors.creamSoft,
            borderRadius: BorderRadius.circular(MoR.md),
          ),
          child: Center(
            child: Text(
              'myoning.com/${draft.slug.isEmpty ? "tu-tienda" : draft.slug}',
              style: MoType.mono(14, weight: FontWeight.w700),
            ),
          ),
        ),
        const Spacer(),
        MoButtonWA(
          label: 'Compartir por WhatsApp',
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Aquí abriríamos WhatsApp con tu link.')),
          ),
        ),
        const SizedBox(height: MoSp.x2),
        OutlinedButton(
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Generador de QR llega en la próxima entrega.')),
          ),
          child: const Text('Generar QR para imprimir'),
        ),
        const SizedBox(height: MoSp.x2),
        TextButton(
          onPressed: () => context.go('/admin'),
          child: const Text('Ir al panel'),
        ),
      ],
    );
  }
}
