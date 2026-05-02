import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/cart.dart';
import '../../services/cart_controller.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../util/clp.dart';
import '../../widgets/mo_button.dart';
import '../../widgets/mo_product_image.dart';
import 'checkout_sheet.dart';

class CartSheet extends ConsumerWidget {
  final String slug;
  const CartSheet({super.key, required this.slug});

  static Future<void> open(BuildContext context, {required String slug}) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: MoColors.cream,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(MoR.xl)),
      ),
      builder: (_) => CartSheet(slug: slug),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (ctx, scrollCtl) {
        return Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: MoSp.x2),
              decoration: BoxDecoration(
                color: MoColors.border,
                borderRadius: BorderRadius.circular(MoR.pill),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  MoSp.x4, MoSp.x2, MoSp.x4, MoSp.x3),
              child: Row(
                children: [
                  Text('Tu carrito',
                      style: MoType.display(19, weight: FontWeight.w600)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: cart.isEmpty
                  ? const _EmptyCart()
                  : ListView.separated(
                      controller: scrollCtl,
                      padding: const EdgeInsets.all(MoSp.x4),
                      itemCount: cart.items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: MoSp.x3),
                      itemBuilder: (ctx, i) {
                        final item = cart.items[i];
                        return _CartItemRow(item: item);
                      },
                    ),
            ),
            if (!cart.isEmpty) _Footer(cart: cart, slug: slug),
          ],
        );
      },
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MoSp.x6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.shopping_basket_outlined,
                size: 36, color: MoColors.inkMuted),
            const SizedBox(height: MoSp.x3),
            Text('Tu carrito está vacío',
                style: MoType.display(17, weight: FontWeight.w600)),
            const SizedBox(height: MoSp.x2),
            Text('Mira los productos disponibles y agrega los que quieras pedir.',
                textAlign: TextAlign.center,
                style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
          ],
        ),
      ),
    );
  }
}

class _CartItemRow extends ConsumerWidget {
  final CartItem item;
  const _CartItemRow({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: MoColors.white,
        border: Border.all(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      padding: const EdgeInsets.all(MoSp.x3),
      child: Row(
        children: [
          MoProductImage(
            url: item.product.imageUrl,
            gradient: item.product.gradient,
            size: 56,
          ),
          const SizedBox(width: MoSp.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.displayName,
                    style: MoType.ui(13, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(clp(item.unitPrice),
                    style: MoType.ui(12)
                        .copyWith(color: MoColors.inkSoft)),
                if (item.slot != null) ...[
                  const SizedBox(height: 2),
                  Text('Retiro: ${item.slot!.dayLabel} · ${item.slot!.hours}',
                      style: MoType.ui(11)
                          .copyWith(color: MoColors.inkMuted)),
                ],
              ],
            ),
          ),
          _MiniStepper(
            value: item.qty,
            onChange: (q) => ref.read(cartProvider.notifier).setQty(item, q),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18, color: MoColors.inkMuted),
            onPressed: () => ref.read(cartProvider.notifier).remove(item),
          ),
        ],
      ),
    );
  }
}

class _MiniStepper extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChange;
  const _MiniStepper({required this.value, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.sm),
        color: MoColors.cream,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        InkWell(
          onTap: () => onChange(value - 1),
          child: const SizedBox(
              width: 28, height: 28, child: Icon(Icons.remove, size: 14)),
        ),
        SizedBox(
          width: 22,
          child: Center(
            child: Text('$value',
                style: MoType.ui(12, weight: FontWeight.w700)),
          ),
        ),
        InkWell(
          onTap: () => onChange(value + 1),
          child: const SizedBox(
              width: 28, height: 28, child: Icon(Icons.add, size: 14)),
        ),
      ]),
    );
  }
}

class _Footer extends StatelessWidget {
  final Cart cart;
  final String slug;
  const _Footer({required this.cart, required this.slug});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.all(MoSp.x4),
        decoration: const BoxDecoration(
          color: MoColors.cream,
          border: Border(top: BorderSide(color: MoColors.border)),
        ),
        child: Column(
          children: [
            Row(children: [
              Text('Subtotal',
                  style: MoType.ui(13)
                      .copyWith(color: MoColors.inkSoft)),
              const Spacer(),
              Text(clp(cart.subtotal),
                  style: MoType.display(19, weight: FontWeight.w700)),
            ]),
            const SizedBox(height: MoSp.x3),
            MoButtonWA(
              label: 'Pedir por WhatsApp · ${clp(cart.subtotal)}',
              onPressed: () {
                Navigator.pop(context);
                CheckoutSheet.open(context, slug: slug);
              },
            ),
          ],
        ),
      ),
    );
  }
}
