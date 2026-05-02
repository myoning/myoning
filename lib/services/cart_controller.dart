import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/cart.dart';
import '../data/models/product.dart';

class CartController extends Notifier<Cart> {
  @override
  Cart build() => const Cart();

  void add(Product product, {ProductVariant? variant, PickupSlot? slot, int qty = 1}) {
    final newItem = CartItem(
      product: product,
      variant: variant,
      slot: slot,
      qty: qty,
    );
    final existing = state.items.indexWhere((i) => i.key == newItem.key);
    final updated = [...state.items];
    if (existing >= 0) {
      updated[existing] =
          updated[existing].copyWith(qty: updated[existing].qty + qty);
    } else {
      updated.add(newItem);
    }
    state = Cart(items: updated);
  }

  void setQty(CartItem item, int qty) {
    if (qty <= 0) {
      remove(item);
      return;
    }
    final updated = [
      for (final i in state.items)
        if (i.key == item.key) i.copyWith(qty: qty) else i,
    ];
    state = Cart(items: updated);
  }

  void remove(CartItem item) {
    state = Cart(items: state.items.where((i) => i.key != item.key).toList());
  }

  void clear() => state = const Cart();
}

final cartProvider =
    NotifierProvider<CartController, Cart>(CartController.new);

class BuyerProfile {
  final String name;
  final String apt;
  const BuyerProfile({required this.name, required this.apt});
}

class BuyerProfileController extends Notifier<BuyerProfile?> {
  @override
  BuyerProfile? build() => null;

  void save(BuyerProfile profile) => state = profile;
}

final buyerProfileProvider =
    NotifierProvider<BuyerProfileController, BuyerProfile?>(
        BuyerProfileController.new);
