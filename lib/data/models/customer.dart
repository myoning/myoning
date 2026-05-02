enum CustomerKind { normal, top, flagged }

class Customer {
  final String id;
  final String name;
  final String initials;
  final String apt;
  final int orderCount;
  final int totalSpent;
  final DateTime? lastOrderAt;
  final CustomerKind kind;

  const Customer({
    required this.id,
    required this.name,
    required this.initials,
    required this.apt,
    required this.orderCount,
    required this.totalSpent,
    required this.lastOrderAt,
    this.kind = CustomerKind.normal,
  });
}
