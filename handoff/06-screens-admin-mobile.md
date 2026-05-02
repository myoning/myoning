# 06 · Admin mobile (Entrega 4) — la prioridad real

**Vero abre el dashboard desde el celular.** Esta es la superficie de uso diario. Todas las pantallas pensadas mobile-first.

## Shell del admin

```
┌─────────────────────┐
│  TopBar (56px)      │  ← contextual por pantalla
├─────────────────────┤
│                     │
│  Scroll content     │  ← bg cream, padding 16
│                     │
│  [FAB +]  ← solo Productos
├─────────────────────┤
│  Bottom nav (62px)  │  ← 5 tabs, badge en activos
└─────────────────────┘
```

### Bottom nav (5 tabs)

| ID | Label | Ícono | Qué agrupa |
|---|---|---|---|
| `home` | Pedidos | home | Pedidos pendientes y resumen |
| `products` | Productos | box | Catálogo + editor |
| `metrics` | Métricas | chart | KPIs y reportes |
| `inbox` | Inbox | mail | Reseñas + notificaciones (badge en sin leer) |
| `more` | Más | menu | Clientes, QR, ajustes, ayuda, plan |

Cada tab muestra ícono 22px + label 9px, color `caramel` cuando activo, `inkMuted` cuando no. Item activo en weight 600.

### TopBar contextual

- 56px alto, `bg white`, `border-bottom border`.
- Botón back (←) si no es root.
- Título display 17px, weight 600.
- Subtítulo opcional 11px `inkMuted`.
- Acción derecha (search, more, save, etc.)

### Sticky bottom CTA

Pantallas de acción (detalle de pedido, editor de producto) tienen un row sticky **encima** del bottom nav con los botones primarios. Padding `12 16 14`, border-top `border`.

## Pantallas

### A1 · Pedidos (home)

1. **Header personalizado** (no TopBar): logo tienda + nombre + uso de leads + bell.
2. **Greeting display** "Hola Vero, esta semana hornea:" 22px.
3. **3 KPIs** en grid: Pedidos / Ventas / Visitas (con delta verde).
4. **Pedidos pendientes** — lista de cards con cliente, dpto, items, precio, status badge, when. Card "nuevo" con border caramelo y bg `rgba(192,138,79,0.06)`.
5. **Resumen de la semana** — card con lista de productos a hornear.

### A2 · Detalle de pedido (tap en tarjeta)

1. **Status hero** — bg según estado (warnBg para nuevo), label uppercase + status grande display + sub.
2. **Cliente** — avatar + nombre + meta + botón chat (mini square).
3. **Pedido** — items con foto + qty + precio, total al pie.
4. **Nota del comprador** — card `creamSoft` con texto en italic.
5. **Entrega** — bloque calendario + fecha + lugar.
6. **Sticky CTA** — "Cancelar" (secondary) + "Aceptar pedido →" (primary caramelo).

**Estados según status del pedido:**

| Estado | Status hero | Sticky CTA |
|---|---|---|
| `pending` | warnBg, "Nuevo" | Cancelar / Aceptar pedido |
| `in-progress` | caramelSoft, "En preparación" | Cancelar / Marcar listo |
| `ready` | successBg, "Listo para retirar" | Cancelar / Notificar comprador |
| `done` | borderSoft, "Entregado" | (ninguno, vista solo lectura) |
| `cancelled` | dangerBg, "Cancelado" | (ninguno) |

### A3 · Productos

- Lista vertical de cards horizontales: foto 56px + nombre + variantes badge + precio + status badge + chevron.
- FAB redondo 56px caramelo en bottom-right (con shadow caramelo).
- Tap en card → editor.
- Search en TopBar.

### B1/B2 · Editor de producto

Scroll vertical con secciones:

1. **Fotos** — grid 4 cols con primera marcada estrella, slot "+" para agregar. Pro = hasta 5, Tiendita = 1.
2. **Datos** — nombre, descripción (textarea), precio + stock en row 2-col.
3. **Estado** — grid 2x2 de buttons segmentados.
4. **Variantes (Pro)** — toggle + card con lista de variantes + botón "+ Agregar variante".
5. **Slots de retiro (Pro)** — toggle + grid de 7 días + nota de horarios.

TopBar: ← + título + botón "Guardar" caramelo a la derecha.

### C1 · Métricas

1. **Period switcher** (pills horizontales scroll): 7 días / 30 días / Mes / Año.
2. **KPIs grid 2×2**: Pedidos / Ventas / Ticket promedio / Cancelación.
3. **Chart** — card con label + valor display + barras de 30 días, las últimas 4 con opacity 1, las anteriores 0.55.
4. **Top productos** — card con lista de productos + barra de proporción.

### C2 · Inbox · Reseñas

- TopBar custom con título + tabs (Reseñas / Notificaciones).
- Tab Reseñas activo: rating promedio + count.
- Lista de reseñas con respuesta inline. Sin responder llevan badge `SIN RESPONDER` y dos botones: "Responder" (caramelo) + "Marcar vista" (secondary).

### D1 · Más

- User card arriba (avatar VG + nombre + "Plan Tiendita" + chevron).
- **Plan card** con gradient caramelo, uso de leads, botón ink "Cambiar".
- Lista vertical de items: Cupones · Clientes · Reseñas · QR y compartir · Editar tienda · Configuración · Ayuda · Cerrar sesión.

Cada item: emoji 32px en cuadrado `creamSoft` + label 13px + sublabel 11px `inkMuted` + chevron.

### D2 · Clientes

Cards horizontales con avatar + nombre + dpto + # pedidos + total + chevron. Top clientes con ⭐ inline. Pausados con badge `PAUSA` rojo y avatar bg `dangerBg`.

### D3 · QR de tu tienda

Centrado:
- Card blanca con QR 200px + border ink 2px.
- Slug en mono.
- Botón "📥 Descargar PNG" (caramelo).
- Botón "🖨️ Imprimir cartel" (secondary).
- Botón "Compartir por WhatsApp" (verde wa).

## Patterns

- **Cards** sin shadow, border 1px.
- **Avatars** 32 (small) / 40 (medium) / 48 (large) con iniciales.
- **Badges** uppercase letterspacing 0.5–1.2, weight 700, fontSize 9–10.
- **Status badges** con bg + ink combo (ver `01-design-system.md`).
- **Chevrons** SVG 14–16px en `inkMuted` al final de filas tappable.
- **Bottom nav** siempre visible excepto en pantallas full-modal (editor de producto si quieres immersive).

## Estados vacíos

- Sin pedidos → "Aún no tienes pedidos hoy. Vuelve más tarde 👀"
- Sin productos → "Tu catálogo está vacío. Agrega tu primer producto" + FAB pulsing.
- Sin reseñas → "Cuando alguien deje una reseña, va a aparecer aquí"
- Sin clientes → "Tus clientes van a aparecer aquí cuando empiecen a pedir"

## Casos a probar

- Tap en tarjeta de pedido nuevo → detalle, scroll fluido.
- Detalle de pedido status `in-progress`: CTAs cambian.
- Editor producto Pro vs Tiendita: variantes/slots ocultos en Tiendita.
- Bottom nav badge: contador correcto en Inbox según reseñas+notifs sin leer.
- Pantalla larga (editor producto): sticky save no se sale.
- Volver con cambios sin guardar: modal "¿Descartar cambios?".
