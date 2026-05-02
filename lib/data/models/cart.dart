import 'product.dart';

class CartItem {
  final Product product;
  final ProductVariant? variant;
  final PickupSlot? slot;
  final int qty;

  const CartItem({
    required this.product,
    this.variant,
    this.slot,
    this.qty = 1,
  });

  int get unitPrice => product.price + (variant?.priceDelta ?? 0);
  int get lineTotal => unitPrice * qty;

  String get displayName =>
      variant == null ? product.name : '${product.name} · ${variant!.name}';

  CartItem copyWith({int? qty, ProductVariant? variant, PickupSlot? slot}) {
    return CartItem(
      product: product,
      variant: variant ?? this.variant,
      slot: slot ?? this.slot,
      qty: qty ?? this.qty,
    );
  }

  String get key => '${product.id}|${variant?.id ?? ''}|${slot?.dayLabel ?? ''}';
}

class Cart {
  final List<CartItem> items;
  const Cart({this.items = const []});

  int get itemCount => items.fold(0, (a, b) => a + b.qty);
  int get subtotal => items.fold(0, (a, b) => a + b.lineTotal);
  bool get isEmpty => items.isEmpty;
}
