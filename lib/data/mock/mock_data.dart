import 'package:flutter/material.dart';

import '../../widgets/mo_status_badge.dart';
import '../models/customer.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/review.dart';
import '../models/store.dart';

class MockData {
  static final Store vero = Store(
    slug: 'vero',
    name: 'Las tortas de Vero',
    emoji: '🍰',
    description:
        'Tortas, lemon pies y galletas horneadas en casa. Encargos con un día de aviso.',
    city: 'Providencia',
    building: 'Edificio Los Cuentos',
    whatsappPhone: '+56912345678',
    rating: 4.9,
    reviewCount: 148,
    salesCount: 412,
    yearsActive: 2,
    bgColor: const Color(0xFFF5E1C8),
    isPaused: false,
    leadsUsed: 248,
    leadsCap: 1000,
    openingDays: const ['mar', 'mie', 'jue', 'vie', 'sab'],
    pickupHours: '17:00 a 20:00',
    policy:
        'Cambios y cancelaciones hasta 24 horas antes del retiro. Después de eso, el pedido se cobra completo.',
    bio:
        'Soy Vero, vivo en el piso 8 desde el 2020. Empecé a hornear en pandemia y ahora vendo tortas y lemon pie a vecinos y vecinas del edificio. Todo se hornea en mi cocina, sin conservantes, con ingredientes que compro en la feria de Pío Nono.',
  );

  static final List<Product> veroProducts = [
    Product(
      id: 'p1',
      name: 'Tres leches de chocolate',
      description:
          'Bizcocho de cacao bañado en mezcla de tres leches y manjar. Para 8 porciones.',
      price: 18000,
      stock: 5,
      status: MoStatus.available,
      gradient: const [Color(0xFF6B4226), Color(0xFF3E2615)],
      variants: const [
        ProductVariant(id: 'v1', name: 'Pequeña', priceDelta: -3000),
        ProductVariant(
            id: 'v2', name: 'Mediana', isDefault: true),
        ProductVariant(id: 'v3', name: 'Grande', priceDelta: 6000),
      ],
      pickupSlots: const [
        PickupSlot(dayLabel: 'Vie 30 may', hours: '17:00–19:00'),
        PickupSlot(dayLabel: 'Sáb 31 may', hours: '11:00–13:00'),
        PickupSlot(dayLabel: 'Sáb 31 may', hours: '17:00–19:00'),
      ],
    ),
    Product(
      id: 'p2',
      name: 'Lemon pie clásico',
      description:
          'Masa quebrada con crema de limón y merengue italiano. Para 6 porciones.',
      price: 15000,
      stock: 3,
      status: MoStatus.available,
      gradient: const [Color(0xFFE8C547), Color(0xFFB89425)],
    ),
    Product(
      id: 'p3',
      name: 'Pack 12 galletas chip',
      description:
          'Galletas de mantequilla con chips de chocolate. Pack de 12 unidades.',
      price: 8500,
      stock: 12,
      status: MoStatus.available,
      gradient: const [Color(0xFFC2956A), Color(0xFF7E5B36)],
    ),
    Product(
      id: 'p4',
      name: 'Brownie con nuez',
      description: 'Bandeja de 9 brownies con nuez tostada y chocolate amargo.',
      price: 12000,
      stock: 0,
      status: MoStatus.soldout,
      gradient: const [Color(0xFF3E2615), Color(0xFF1A0F08)],
    ),
    Product(
      id: 'p5',
      name: 'Torta de zanahoria',
      description:
          'Bizcocho de zanahoria con frosting de queso crema. Por encargo, 48 horas.',
      price: 22000,
      stock: 99,
      status: MoStatus.oncommission,
      gradient: const [Color(0xFFD18C45), Color(0xFF8C5A22)],
    ),
    Product(
      id: 'p6',
      name: 'Pack mini cupcakes',
      description: '6 cupcakes surtidos. Sabores rotativos.',
      price: 9500,
      stock: 2,
      status: MoStatus.lowstock,
      gradient: const [Color(0xFFE8B4D2), Color(0xFFB8748F)],
    ),
  ];

  static List<Order> veroOrders() {
    final now = DateTime.now();
    return [
      Order(
        id: 'o1',
        customerName: 'Camila Rojas',
        customerApt: 'Dpto 808',
        customerInitials: 'CR',
        lines: const [
          OrderLine(
            productName: 'Tres leches de chocolate',
            variantName: 'Mediana',
            qty: 1,
            unitPrice: 18000,
            gradientHex: [0xFF6B4226, 0xFF3E2615],
          ),
          OrderLine(
            productName: 'Lemon pie clásico',
            qty: 2,
            unitPrice: 15000,
            gradientHex: [0xFFE8C547, 0xFFB89425],
          ),
        ],
        status: OrderStatus.pending,
        placedAt: now.subtract(const Duration(minutes: 12)),
        pickupAt: now.add(const Duration(days: 1, hours: 5)),
        pickupHours: '18:00–19:00',
        note: 'Para el cumple de mi mamá. Si pueden ponerle "Feliz cumple Tata" arriba sería un sueño.',
      ),
      Order(
        id: 'o2',
        customerName: 'María Pizarro',
        customerApt: 'Dpto 304',
        customerInitials: 'MP',
        lines: const [
          OrderLine(
            productName: 'Pack 12 galletas chip',
            qty: 1,
            unitPrice: 8500,
            gradientHex: [0xFFC2956A, 0xFF7E5B36],
          ),
        ],
        status: OrderStatus.inProgress,
        placedAt: now.subtract(const Duration(hours: 3)),
        pickupAt: now.add(const Duration(hours: 6)),
        pickupHours: '19:00–20:00',
      ),
      Order(
        id: 'o3',
        customerName: 'Joaquín Vera',
        customerApt: 'Dpto 1102',
        customerInitials: 'JV',
        lines: const [
          OrderLine(
            productName: 'Tres leches de chocolate',
            variantName: 'Grande',
            qty: 1,
            unitPrice: 24000,
            gradientHex: [0xFF6B4226, 0xFF3E2615],
          ),
        ],
        status: OrderStatus.ready,
        placedAt: now.subtract(const Duration(hours: 8)),
        pickupAt: now.add(const Duration(hours: 1)),
        pickupHours: '18:00–19:00',
      ),
    ];
  }

  static List<OpenCart> openCarts() {
    return [
      OpenCart(
        displayName: 'Carla',
        apt: 'Dpto 202',
        itemCount: 2,
        subtotal: 26500,
        since: const Duration(minutes: 12),
      ),
      OpenCart(
        displayName: 'Visitante',
        anonymous: true,
        itemCount: 1,
        subtotal: 18000,
        since: const Duration(minutes: 38),
      ),
      OpenCart(
        displayName: 'Pedro',
        apt: 'Dpto 506',
        itemCount: 4,
        subtotal: 64000,
        since: const Duration(hours: 2),
      ),
    ];
  }

  static List<Review> reviews() {
    final now = DateTime.now();
    return [
      Review(
        id: 'r1',
        authorName: 'Camila Rojas',
        authorInitials: 'CR',
        rating: 5,
        text:
            'Las tortas de Vero son lo mejor del edificio. La de tres leches es para llorar.',
        placedAt: now.subtract(const Duration(days: 4)),
        productName: 'Tres leches de chocolate',
        reply: 'Gracias Cami, te quiero ❤️',
      ),
      Review(
        id: 'r2',
        authorName: 'Joaquín Vera',
        authorInitials: 'JV',
        rating: 5,
        text: 'Encargué para el cumple de mi señora. Pidió que pidiera otra al día siguiente jaja.',
        placedAt: now.subtract(const Duration(days: 9)),
        productName: 'Lemon pie clásico',
      ),
      Review(
        id: 'r3',
        authorName: 'María Pizarro',
        authorInitials: 'MP',
        rating: 4,
        text:
            'Las galletas estaban ricas pero un poco más blandas de lo que esperaba. Igual las pediría de nuevo.',
        placedAt: now.subtract(const Duration(days: 14)),
        productName: 'Pack 12 galletas chip',
      ),
    ];
  }

  static List<Customer> customers() {
    final now = DateTime.now();
    return [
      Customer(
        id: 'c1',
        name: 'Camila Rojas',
        initials: 'CR',
        apt: 'Dpto 808',
        orderCount: 14,
        totalSpent: 248000,
        lastOrderAt: now.subtract(const Duration(days: 3)),
        kind: CustomerKind.top,
      ),
      Customer(
        id: 'c2',
        name: 'Joaquín Vera',
        initials: 'JV',
        apt: 'Dpto 1102',
        orderCount: 8,
        totalSpent: 162000,
        lastOrderAt: now.subtract(const Duration(days: 9)),
        kind: CustomerKind.normal,
      ),
      Customer(
        id: 'c3',
        name: 'Daniel Toro',
        initials: 'DT',
        apt: 'Dpto 401',
        orderCount: 1,
        totalSpent: 8500,
        lastOrderAt: now.subtract(const Duration(days: 60)),
        kind: CustomerKind.flagged,
      ),
    ];
  }
}
