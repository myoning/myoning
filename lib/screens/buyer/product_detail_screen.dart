import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/product.dart';
import '../../data/models/store.dart';
import '../../services/cart_controller.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../util/clp.dart';
import '../../widgets/mo_button.dart';
import '../../widgets/mo_product_image.dart';
import '../../widgets/mo_status_badge.dart';

/// F3 — Sticky CTA + stepper agrupado con el precio.
class ProductDetailScreen extends ConsumerStatefulWidget {
  final Store store;
  final Product product;

  const ProductDetailScreen({
    super.key,
    required this.store,
    required this.product,
  });

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int qty = 1;
  ProductVariant? selectedVariant;
  PickupSlot? selectedSlot;

  @override
  void initState() {
    super.initState();
    if (widget.product.hasVariants) {
      selectedVariant = widget.product.variants.firstWhere(
        (v) => v.isDefault,
        orElse: () => widget.product.variants.first,
      );
    }
    if (widget.product.hasSlots) {
      selectedSlot = widget.product.pickupSlots.first;
    }
  }

  int get unitPrice =>
      widget.product.price + (selectedVariant?.priceDelta ?? 0);
  int get total => unitPrice * qty;

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return Scaffold(
      appBar: AppBar(title: Text(p.name, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            MoProductImageLarge(url: p.imageUrl, gradient: p.gradient),
            Padding(
              padding: const EdgeInsets.all(MoSp.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          p.name,
                          style: MoType.display(22, weight: FontWeight.w600),
                        ),
                      ),
                      MoStatusBadge(status: p.status),
                    ],
                  ),
                  const SizedBox(height: MoSp.x3),
                  // F3: precio + stepper agrupados
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        clp(unitPrice),
                        style: MoType.display(22, weight: FontWeight.w700),
                      ),
                      _Stepper(
                        value: qty,
                        max: p.stock > 0 ? p.stock : 1,
                        onChange: (v) => setState(() => qty = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: MoSp.x4),
                  Text(
                    p.description,
                    style: MoType.ui(
                      13,
                    ).copyWith(color: MoColors.inkSoft, height: 1.5),
                  ),
                  if (p.hasVariants) ...[
                    const SizedBox(height: MoSp.x5),
                    _SectionLabel('Tamaño'),
                    const SizedBox(height: MoSp.x2),
                    _VariantPills(
                      variants: p.variants,
                      selected: selectedVariant,
                      onSelect: (v) => setState(() => selectedVariant = v),
                    ),
                  ],
                  if (p.hasSlots) ...[
                    const SizedBox(height: MoSp.x5),
                    _SectionLabel('Cuándo retirar'),
                    const SizedBox(height: MoSp.x2),
                    _SlotPills(
                      slots: p.pickupSlots,
                      selected: selectedSlot,
                      onSelect: (s) => setState(() => selectedSlot = s),
                    ),
                  ],
                  const SizedBox(height: 120),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            MoSp.x4,
            MoSp.x3,
            MoSp.x4,
            MoSp.x4,
          ),
          decoration: const BoxDecoration(
            color: MoColors.cream,
            border: Border(top: BorderSide(color: MoColors.border)),
          ),
          child: MoButton(
            label: qty > 1
                ? 'Agregar al carrito · $qty · ${clp(total)}'
                : 'Agregar al carrito · ${clp(total)}',
            expand: true,
            onPressed: p.status == MoStatus.soldout
                ? null
                : () {
                    ref
                        .read(cartProvider.notifier)
                        .add(
                          p,
                          variant: selectedVariant,
                          slot: selectedSlot,
                          qty: qty,
                        );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Agregado: ${p.name}'),
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                    context.pop();
                  },
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: MoType.ui(
        9,
        weight: FontWeight.w700,
      ).copyWith(color: MoColors.inkMuted, letterSpacing: 1.2),
    );
  }
}

class _Stepper extends StatelessWidget {
  final int value;
  final int max;
  final ValueChanged<int> onChange;

  const _Stepper({
    required this.value,
    required this.max,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.md),
        color: MoColors.white,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn(Icons.remove, value > 1 ? () => onChange(value - 1) : null),
          SizedBox(
            width: 32,
            child: Center(
              child: Text(
                '$value',
                style: MoType.ui(14, weight: FontWeight.w700),
              ),
            ),
          ),
          _btn(Icons.add, value < max ? () => onChange(value + 1) : null),
        ],
      ),
    );
  }

  Widget _btn(IconData icon, VoidCallback? onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(MoR.md),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            icon,
            size: 16,
            color: onTap == null ? MoColors.inkMuted : MoColors.ink,
          ),
        ),
      ),
    );
  }
}

class _VariantPills extends StatelessWidget {
  final List<ProductVariant> variants;
  final ProductVariant? selected;
  final ValueChanged<ProductVariant> onSelect;

  const _VariantPills({
    required this.variants,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: MoSp.x2,
      runSpacing: MoSp.x2,
      children: variants.map((v) {
        final isSelected = v.id == selected?.id;
        return GestureDetector(
          onTap: v.inStock ? () => onSelect(v) : null,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: MoSp.x4,
              vertical: MoSp.x2,
            ),
            decoration: BoxDecoration(
              color: isSelected ? MoColors.caramelSoft : MoColors.white,
              border: Border.all(
                color: isSelected ? MoColors.caramelDark : MoColors.border,
                width: isSelected ? 1.5 : 1,
              ),
              borderRadius: BorderRadius.circular(MoR.pill),
            ),
            child: Text(
              v.priceDelta == 0
                  ? v.name
                  : '${v.name} ${v.priceDelta > 0 ? '+' : '−'}${clp(v.priceDelta.abs())}',
              style:
                  MoType.ui(
                    12,
                    weight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ).copyWith(
                    color: isSelected ? MoColors.caramelDark : MoColors.ink,
                  ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _SlotPills extends StatelessWidget {
  final List<PickupSlot> slots;
  final PickupSlot? selected;
  final ValueChanged<PickupSlot> onSelect;

  const _SlotPills({
    required this.slots,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: slots.length,
        separatorBuilder: (_, _) => const SizedBox(width: MoSp.x2),
        itemBuilder: (ctx, i) {
          final s = slots[i];
          final isSelected = s == selected;
          return GestureDetector(
            onTap: s.available ? () => onSelect(s) : null,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: MoSp.x3,
                vertical: MoSp.x2,
              ),
              decoration: BoxDecoration(
                color: isSelected ? MoColors.caramelSoft : MoColors.white,
                border: Border.all(
                  color: isSelected ? MoColors.caramelDark : MoColors.border,
                  width: isSelected ? 1.5 : 1,
                ),
                borderRadius: BorderRadius.circular(MoR.md),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.dayLabel,
                    style: MoType.ui(11, weight: FontWeight.w700).copyWith(
                      color: isSelected ? MoColors.caramelDark : MoColors.ink,
                    ),
                  ),
                  Text(
                    s.hours,
                    style: MoType.ui(11).copyWith(color: MoColors.inkSoft),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
