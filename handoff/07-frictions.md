# 07 · Fricciones detectadas (4 mejoras al implementar)

Durante el diseño se detectaron 4 puntos de fricción del prototipo original. Implementarlas como mejoras nativas en Flutter — no son bugs, son decisiones de UX que mejoran el flujo.

## F1 · Carritos abiertos visibles en Pedidos (Opción D)

**Problema:** Vero solo ve "pedidos confirmados" — los compradores que tienen items en el carrito pero no presionaron "Pedir por WhatsApp" son invisibles. Pierde oportunidades.

**Solución:** En la home de Pedidos, debajo de "Pedidos pendientes" agregar una sección **"Carritos abiertos"** colapsada por default.

```
Pedidos pendientes  [3]
... (cards de pedidos)

▾ Carritos abiertos · 5 personas
   (al expandir muestra lista compacta)
```

Cada item de carrito abierto:
- Avatar + nombre (si está logged) o "Visitante anónimo"
- Items en carrito + monto
- "Hace 12 min" / "Hace 2h"
- Sin botones de acción — solo visibilidad

**Implementación Flutter:**

```dart
// lib/screens/admin/orders_home.dart
ExpansionTile(
  initiallyExpanded: false,
  tilePadding: EdgeInsets.zero,
  childrenPadding: EdgeInsets.zero,
  shape: Border(),
  title: Row(
    children: [
      Text('Carritos abiertos', style: MoType.display(15, weight: FontWeight.w600)),
      SizedBox(width: 8),
      _CountBadge(value: openCarts.length, color: MoColors.inkMuted),
    ],
  ),
  children: openCarts.map((c) => _OpenCartRow(cart: c)).toList(),
)
```

**Privacidad:** mostrar solo el primer nombre + dpto. No mostrar teléfono ni email del comprador en este nivel.

## F2 · Checkout sin cascada de permisos

**Problema:** Al presionar "Pedir por WhatsApp" en el carrito, el flujo original pedía: confirmar identidad → confirmar dirección → confirmar slot → confirmar mensaje → abrir WhatsApp. Demasiados pasos.

**Solución:** **Una sola sheet** con todo lo necesario, scroll vertical, con un solo botón al fondo.

```
┌──────────────────────────┐
│ Confirmar pedido          │
├──────────────────────────┤
│ Tu nombre y dpto          │
│ [Camila Rojas ▾]          │
│                          │
│ Cuándo retirar            │
│ Sáb 4 jun · 18:00 ▾       │
│                          │
│ Mensaje (opcional)        │
│ [textarea]                │
├──────────────────────────┤
│ [Pedir por WhatsApp →]   │
└──────────────────────────┘
```

**Implementación Flutter:**

```dart
// lib/screens/buyer/checkout_sheet.dart
class CheckoutSheet extends StatefulWidget {
  final List<CartItem> items;
  // ... abre como bottomSheet, snap 75% / 100%
}
```

Datos en `SharedPreferences` para auto-llenar después de la primera vez.

## F3 · CTA fuera del scroll + stepper agrupado

**Problema:** En detalle de producto, el botón "Agregar al carrito" estaba dentro del scroll. Se perdía. Y el stepper de cantidad estaba lejos del precio.

**Solución:**

1. **Botón "Agregar al carrito" sticky bottom**, siempre visible, con monto actualizado:
   - "Agregar al carrito · $18.000"
   - Si la cantidad es >1: "Agregar al carrito · 2 · $36.000"

2. **Stepper agrupado con el precio**, no al final del form:
   ```
   $18.000        [−  1  +]
   ```

**Implementación Flutter:**

```dart
Scaffold(
  body: ListView(...), // contenido scrolleable
  bottomNavigationBar: _StickyAddToCart(
    qty: qty,
    unitPrice: product.price,
    onAdd: () => cart.add(...),
  ),
)
```

## F4 · Placeholder neutro de tiendas

**Problema:** Cuando el comprador llega a un slug que no existe o a una tienda sin productos, el original mostraba el logo myoning grande + "404 Not Found". Se sentía como saas-genérico.

**Solución:** Placeholder cálido, neutro, no agresivo:

- Ilustración mínima (un toldo, un canasto, abstracto, gradiente caramel)
- "No encontramos esta tienda"
- Subtítulo: "Quizás cambió de nombre o todavía no se publicó."
- 2 CTAs sutiles:
  - "Buscar en mi edificio →" (link)
  - "Crear mi propia tienda →" (link sutil)
- **No mostrar logo myoning gigante.** El branding va al pie, en small.

Lo mismo para tienda en pausa, tienda sin productos: cada una con su propio mensaje cálido.

```dart
class EmptyStorePlaceholder extends StatelessWidget {
  final String title;
  final String subtitle;
  // ... fondo cream, ilustración SVG sutil, copy en español-CL
}
```

## Resumen de implementación

| Fricción | Dónde | Esfuerzo |
|---|---|---|
| F1 · Carritos abiertos | `orders_home.dart` | 1 día (incluye backend tracking de carritos) |
| F2 · Checkout simple | `checkout_sheet.dart` | 1 día |
| F3 · CTA sticky + stepper | `product_detail.dart` | medio día |
| F4 · Placeholder neutro | `empty_store.dart` | medio día |

**Orden recomendado:** F3 → F4 → F2 → F1. Las dos primeras son rápidas y le suben mucho la calidad percibida al comprador. F2 mejora conversión. F1 requiere backend support.
