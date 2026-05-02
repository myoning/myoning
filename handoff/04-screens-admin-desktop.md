# 04 · Admin desktop (Entrega 2)

Web app responsive a 1280px+. Vero la abre desde el escritorio para tareas largas: rediseñar la tienda, ver métricas con detalle, exportar reportes, configurar.

> **Recomendación:** lanzá primero solo mobile. Desktop puede ser v2. Si decides hacerlo, sigue este doc.

## Layout general

```
┌──────┬─────────────────────────────────────┐
│      │  Topbar contextual (breadcrumbs)    │
│ Side ├─────────────────────────────────────┤
│ bar  │                                     │
│      │  Contenido scroll                   │
│ 240  │  (max-width 1100, centrado)         │
│ px   │                                     │
└──────┴─────────────────────────────────────┘
```

### Sidebar (240px, fija)

- Logo myoning arriba (32px)
- Nav items: Pedidos · Productos · Métricas · Clientes · Reseñas · Cupones · Ajustes
- Cada item: ícono 16px + label 13px, padding 10×14, radio sm
- Item activo: bg `caramelSoft`, ink `caramelDark`, weight 600
- Plan card al fondo de la sidebar (mini card con uso de leads + botón "Cambiar")
- User card abajo del todo (avatar + nombre + chevron)

### Topbar (56px)

- Breadcrumb tipo "Productos / Tres leches de chocolate"
- Buscador global a la derecha (atajo `/`)
- Bell de notifs con badge

## Pantallas (todas dentro del shell)

### Pedidos (home)

1. **Greeting** — "Hola Vero, esta semana hornea:" 26px display
2. **KPI row** — 4 KPIs grandes: Pedidos / Ventas / Visitas / Conversión
3. **Pendientes** (col izquierda 7/12) — lista de tarjetas con cliente, items, status, when
4. **Próxima entrega** (col derecha 5/12) — card destacada con próximo retiro
5. **Resumen semana** (debajo) — "Esta semana hornea: 4 tortas, 6 lemon pies, 9 pks galletas, 3 brownies"

**Variante "semana ocupada":**
- Banner amber arriba: "248 / 1.000 leads usados este mes" con CTA "Subir a Pro"
- Más pendientes en lista

### Productos

- Lista vertical con drag handle a la izquierda (reordenar)
- Cada fila: drag · imagen · nombre · precio · stock · status badge · toggle visible · botón "Editar"
- Botón "+ Agregar producto" arriba a la derecha

### Métricas

- Period switcher pills arriba (7d, 30d, mes, año, custom)
- Grid 2×2 de KPIs grandes
- Chart línea ventas diarias (full width, 220px alto)
- Top productos (lista con barras de proporción)
- Tabla de pedidos con CSV export

### Clientes

- Tabla con: avatar, nombre, dpto, # pedidos, total gastado, badge (top/normal/flagged), última compra
- Buscador, filtros (top, flagged, todos)
- Click en fila → drawer con historial completo + botón "Pausar cliente"

### Reseñas

- Lista de cards con avatar, nombre, rating, fecha, producto, texto
- Sin responder con badge `SIN RESPONDER` y card destacada
- Inline reply: textarea expandible bajo cada reseña
- Filtros por rating

### Cupones (Pro)

- Grid de cards con visual de cupón troquelado
- Cada card: código mono grande, descuento %, uso (3/100), vencimiento
- Botón "+ Crear cupón"
- Vacío para Tiendita: card upsell con CTA "Subir a Pro"

### Ajustes

- Plan card grande arriba (gradient caramelo, uso, botón cambiar)
- Sección Datos: nombre tienda, slug, descripción, ciudad, WhatsApp
- Sección Apariencia: bgColor, emoji, paleta de status
- Sección Anti-abuso: lista de IPs/clientes bloqueados manualmente
- Zona de peligro: pausar tienda, cerrar tienda, eliminar cuenta

### Leads agotados (vista dueña)

Modal/banner que aparece cuando se llega al cupo:

- Hero amber: "Llegaste al límite de leads del mes"
- Explicación corta
- 2 CTAs: "Subir a Pro" (primario) y "Esperar al mes que viene"
- "Mientras tanto, tu tienda muestra mensaje de 'completa este mes' a los compradores"

## Patterns

- Cards con border 1px, sin shadow.
- Tablas con border-bottom entre filas, hover `creamSoft`.
- Modales con overlay `rgba(42,42,42,0.4)`, sheet centrado, max-width 540px.
- Toasts en bottom-right: éxito caramelo, error danger.
- Confirms destructivos en modal (no toast).

## Casos a probar

- Tienda con 0 pedidos → estado vacío amable
- Tienda con 100+ productos → paginación o virtualización
- Métrica sin datos del período → "Aún no hay datos"
- Reseña con 1500 caracteres → expandir/colapsar
- Cupón vencido → badge `Vencido` y bg `dangerBg`
