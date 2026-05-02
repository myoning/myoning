import 'package:flutter/material.dart';

import '../../widgets/mo_status_badge.dart';

class ProductVariant {
  final String id;
  final String name;
  final int priceDelta;
  final bool isDefault;
  final bool inStock;

  const ProductVariant({
    required this.id,
    required this.name,
    this.priceDelta = 0,
    this.isDefault = false,
    this.inStock = true,
  });
}

class PickupSlot {
  final String dayLabel;
  final String hours;
  final bool available;

  const PickupSlot({
    required this.dayLabel,
    required this.hours,
    this.available = true,
  });
}

class Product {
  final String id;
  final String name;
  final String description;
  final int price;
  final int stock;
  final MoStatus status;
  final String? imageUrl;
  final List<Color> gradient;
  final List<ProductVariant> variants;
  final List<PickupSlot> pickupSlots;
  final bool visible;

  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
    required this.status,
    this.imageUrl,
    required this.gradient,
    this.variants = const [],
    this.pickupSlots = const [],
    this.visible = true,
  });

  bool get hasVariants => variants.isNotEmpty;
  bool get hasSlots => pickupSlots.isNotEmpty;
}
