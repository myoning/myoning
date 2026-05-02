# 03 · Comprador — Tienda pública (Entrega 1)

La pantalla que ve cualquier persona que abre `myoning.com/<slug>` desde el celular. **Siempre mobile.**

## Contexto

Camila vive en el piso 3 del edificio Los Cuentos. Vio en el grupo de WhatsApp del edificio un cartel con QR de "Las tortas de Vero". Lo escanea, le abre `myoning.com/vero` en el browser de su celular. **Esa primera pantalla decide si compra o se va.**

No hay app que descargar, no hay registro. Solo: ver → elegir → mandar mensaje.

## Pantallas

### 1. Storefront (home de la tienda)

**Estructura vertical:**

1. **Header de tienda** (160–200px alt)
   - Banner color (`bgColor` configurable por la dueña, default `caramelSoft`)
   - Avatar redondo con iniciales (`VG`) en el centro-izquierda, 56px
   - Nombre tienda — display 22px, weight 600
   - Línea meta: `⭐ 4.9 · 148 ventas · 2 años en el edificio`
   - Descripción 2 líneas, `inkSoft` 13px
   - Pill de ubicación: `📍 Edificio Los Cuentos · Providencia`

2. **Tabs** (sticky)
   - "Productos" (default activo)
   - "Reseñas" (148)
   - "Sobre"

3. **Grid de productos** — 2 columnas
   - Card por producto: image 1:1, nombre, precio, status badge
   - Card "agotado" con opacity 0.5 y badge "Agotado"
   - Tap → detalle de producto

4. **Sticky bottom (cuando hay carrito)**
   - "Ver carrito · 3 items · $48.000" en caramelo
   - Tap → abre carrito sheet

### 2. Detalle de producto

Sheet o full screen (mobile) con:

1. **Foto grande** — placeholder gradiente o foto si subió
2. **Nombre + precio + status badge**
3. **Descripción** — `inkSoft` 13px, line-height 1.5
4. **Selector de variantes** (solo si Pro y tiene variantes)
   - Pills horizontales: "Pequeña −$3.000", "Mediana", "Grande +$6.000"
   - Default = la marcada como `def` por la dueña
5. **Selector de slot de retiro** (solo si Pro y tiene slots)
   - Días de la semana en scroll horizontal con disponibilidad
   - Horario al elegir día
6. **Stepper de cantidad** — −/N/+, min 1, max según stock
7. **Sticky bottom** — "Agregar al carrito · $18.000" en caramelo

### 3. Carrito (sheet bottom)

1. **Lista de items**
   - Foto pequeña, nombre + variante, qty stepper, precio
   - Botón eliminar (ícono `×`) a la derecha
2. **Subtotal**
3. **Nota opcional** — textarea expandible: "Mensaje para Vero (opcional)"
4. **Sticky bottom** — botón verde WhatsApp:
   - "Pedir por WhatsApp · $48.000"
   - Al tap: arma mensaje y abre `wa.me`

### 4. Mensaje WhatsApp generado

Plantilla:

```
Hola Vero! 👋
Quiero hacer un pedido:

• 1× Tres leches de chocolate · $18.000
• 2× Lemon pie · $30.000

Total: $48.000

Para retirar: Sáb 4 de junio · 18:00–19:00
Soy Camila, dpto 808.

(Mensaje pre-armado por myoning.com/vero)
```

URL-encode todo y abrir `https://wa.me/56912345678?text=<encoded>`.

### 5. Reseñas (tab)

Lista de reseñas con autor (initial), rating estrellas, texto, fecha, producto. Filtrable por rating.

### 6. Sobre (tab)

- Bio larga
- Horarios de atención
- Política de cambios/cancelación
- "Reportar tienda" al fondo (link sutil)

### 7. Estado: leads agotados

Si la dueña pasó su cupo del mes:

- Banner suave arriba: "Esta tienda está completa este mes. Vuelve el 1 del mes que viene." con ícono ⏳
- Productos visibles pero **sin botón de pedido** (deshabilitado, no oculto).
- **No culpar al comprador**, no decir "el plan de la tienda está lleno". Solo "completa este mes".

### 8. Tienda no existe / 404

Pantalla amable: "No encontramos esta tienda" + ilustración mínima + link "Buscar tiendas en mi edificio" (si hay directory) o "Crear mi propia tienda" (CTA dueña).

## Reglas de UX

- **Sin login.** El comprador nunca crea cuenta.
- **Sin checkout dentro de la app.** El "pago" pasa fuera (WhatsApp).
- **Sin tracking de pedido en la app del comprador.** El estado del pedido vive en WhatsApp con la dueña.
- **El botón de WhatsApp es verde** (`MoColors.wa`). El resto de CTAs son caramelo.
- **El sticky de carrito siempre arriba del fold inferior**, encima del nav del browser cuando aplique.

## Empty states

- Tienda sin productos → "Esta tienda aún no tiene productos publicados"
- Carrito vacío → "Tu carrito está vacío. Mira los productos disponibles"
- Sin reseñas → "Aún no hay reseñas. Sé la primera en pedir!"

## Performance

- **Lazy load de imágenes** del grid — Flutter `Image` con `loadingBuilder` o `cached_network_image`.
- **Skeleton shimmer** mientras carga, no spinner.
- **Caché del catálogo** — si la conexión cae, mostrar la última versión + banner offline.

## Acceso

- Tap targets mínimo 44px.
- Contraste WCAG AA en texto sobre `caramelSoft`.
- Status badges no usar solo color (también texto): "Agotado" no solo es amarillo, dice "Agotado".

## Casos a probar

| Caso | Esperado |
|---|---|
| Slug inválido | 404 amable |
| Tienda en pausa | Banner "esta tienda está en pausa" + sin botones de pedido |
| Producto soldout en carrito | Pill "Agotado" + qty deshabilitada, no eliminado |
| Producto editado mientras tenía algo en carrito (precio cambió) | Banner "el precio cambió" al abrir carrito |
| Sin conexión | Mostrar caché + banner offline |
| Variante sin stock | Pill deshabilitada con "Agotada" |
| Click "Pedir" sin items | Botón deshabilitado |
| Mensaje WA muy largo (>2000 chars) | Truncar con "...y más en mi pedido" |
