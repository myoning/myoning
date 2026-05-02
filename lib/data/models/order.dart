enum OrderStatus { pending, inProgress, ready, done, cancelled }

class OrderLine {
  final String productName;
  final String? variantName;
  final int qty;
  final int unitPrice;
  final List<int>? gradientHex;

  const OrderLine({
    required this.productName,
    this.variantName,
    required this.qty,
    required this.unitPrice,
    this.gradientHex,
  });

  int get lineTotal => unitPrice * qty;
}

class Order {
  final String id;
  final String customerName;
  final String customerApt;
  final String customerInitials;
  final List<OrderLine> lines;
  final OrderStatus status;
  final DateTime placedAt;
  final DateTime pickupAt;
  final String pickupHours;
  final String? note;
  final bool isFlagged;

  const Order({
    required this.id,
    required this.customerName,
    required this.customerApt,
    required this.customerInitials,
    required this.lines,
    required this.status,
    required this.placedAt,
    required this.pickupAt,
    required this.pickupHours,
    this.note,
    this.isFlagged = false,
  });

  int get total => lines.fold(0, (a, b) => a + b.lineTotal);
}

class OpenCart {
  final String displayName;
  final String? apt;
  final int itemCount;
  final int subtotal;
  final Duration since;
  final bool anonymous;

  const OpenCart({
    required this.displayName,
    this.apt,
    required this.itemCount,
    required this.subtotal,
    required this.since,
    this.anonymous = false,
  });
}
