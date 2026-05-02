# 02 · Flutter Roadmap

Orden recomendado para implementar MyOning v2. Cada fase se entrega como diff, se revisa, se merge antes de pasar a la siguiente.

## Stack base

- **Flutter** estable más reciente
- **Material 3** como base (override por theme)
- **`go_router`** para navegación con deep links (el comprador llega por `myoning.com/<slug>`)
- **`google_fonts`** para Fraunces + Inter + JetBrains Mono
- **`riverpod`** o `bloc` para estado (preferencia del equipo)
- Backend asumido: REST + WhatsApp Cloud API en el server side

## Fase 0 — Setup (medio día)

1. Crear proyecto Flutter, configurar Material 3.
2. Implementar `lib/theme/` completo según `01-design-system.md`:
   - `colors.dart`, `typography.dart`, `spacing.dart`, `radii.dart`
   - `mo_theme.dart` con `ThemeData` que use estos tokens
3. Crear componentes base en `lib/widgets/`:
   - `MoCard`, `MoButton`, `MoButtonWA`, `MoStatusBadge`, `MoAvatar`, `MoProductImage`, `MoStars`
4. Smoke test: una pantalla `Hello Vero` con todos los componentes en una grilla, para validar que el theme se ve bien.

## Fase 1 — Tienda pública del comprador (3–5 días)

**Por qué primero:** es la única superficie que ve cualquier persona externa. Si esto está mal, ni siquiera llegas a tener Veros.

Implementar según `03-screens-comprador.md`:

1. **Routing** — `myoning.app/<slug>` resuelve a `StoreScreen(slug)`. Slug inválido → 404 amable.
2. **Header de tienda** — avatar, nombre, rating, descripción, dirección.
3. **Grid de productos** — 2 columnas, card con image/name/price/status.
4. **Detalle de producto** — full screen con foto grande, descripción, selector de variantes (Pro), stepper de cantidad, botón "Agregar al carrito".
5. **Carrito** — sheet desde abajo con items, subtotal, botón "Pedir por WhatsApp".
6. **Generación del mensaje WhatsApp** — al presionar el botón, abrir `https://wa.me/<número>?text=<mensaje url-encoded>`.
7. **Estado vacío de tienda** — si no tiene productos, placeholder amable.
8. **Estado leads agotados** — banner suave si la tienda excedió cupo, sin culpar al comprador.

**Casos de borde:**
- Tienda no existe (slug inválido)
- Tienda en pausa
- Producto agotado dentro del carrito (deshabilitado, no eliminado)
- Sin conexión

## Fase 2 — Onboarding + auth (2–3 días)

Según `05-screens-onboarding-editores.md`, sección "Onboarding".

1. Splash con logo myoning.
2. Login (teléfono + OTP por WhatsApp idealmente, o email).
3. Onboarding de 4 pasos: nombre tienda → emoji/color → primer producto → publicar.
4. Pantalla de "tu tienda está lista" con QR + link compartible.

## Fase 3 — Admin mobile, flujo diario (5–7 días)

**Esto es lo que Vero abre 10 veces al día.** Prioridad alta.

Según `06-screens-admin-mobile.md`:

1. **Bottom nav** de 5 tabs (Pedidos, Productos, Métricas, Inbox, Más).
2. **Pedidos (home)** — saludo, KPIs, lista de pendientes, resumen semana.
3. **Detalle de pedido** — la pantalla con sticky CTA "Aceptar pedido". Es la de mayor tráfico de toques.
4. **Productos lista** con FAB +.
5. **Editor de producto mobile** — fotos, datos, estado, variantes (Pro), slots (Pro).
6. **Métricas** — period switcher + KPIs + chart + top.
7. **Inbox / Reseñas** — con respuesta inline.
8. **Más** — menú agrupando clientes, QR, ajustes, ayuda, plan card.

**Patrones a respetar:**
- TopBar contextual por pantalla (sin sidebar, sin breadcrumbs).
- Sticky CTAs en pantallas de acción.
- Estados vacíos amables ("Aún no tienes pedidos hoy" + ilustración mínima).
- Pull-to-refresh en listas.
- Tap en tarjeta de pedido → detalle. Long-press → menú contextual (cancelar, marcar listo).

## Fase 4 — Editores mobile largos (3–4 días)

Editor de tienda, editor de cupones (Pro), QR + compartir.

Según `05-screens-onboarding-editores.md`.

## Fase 5 — Admin desktop responsive (opcional, 4–6 días)

Si quieres dar acceso desde escritorio (algunas Veros lo prefieren para tareas largas):

Según `04-screens-admin-desktop.md` — sidebar fijo, layouts amplios.

Pero **recomendación honesta:** lanzá primero solo mobile. La adopción real vive ahí. Desktop puede ser v2.

## Fase 6 — Pulido + fricciones (continuo)

Aplicar las 4 mejoras UX detectadas en `07-frictions.md`:

1. **F1** — carritos abiertos visibles en Pedidos
2. **F2** — checkout sin cascada de permisos
3. **F3** — CTA de checkout fuera del scroll + stepper agrupado
4. **F4** — placeholder neutro de tiendas

Ninguna es bloqueante. Pero todas suman.

## Definition of Done por fase

- [ ] Código formateado (`dart format`).
- [ ] Sin warnings de `flutter analyze`.
- [ ] Probado en Android (Pixel 6) y iOS (iPhone 13).
- [ ] Sin overflows en pantallas chicas (375x667).
- [ ] Tap targets ≥ 44px.
- [ ] Strings en español de Chile, sin "ustedes".
- [ ] Screenshots de cada pantalla en `docs/screenshots/`.

## Anti-patterns

**No hacer:**

- ❌ Material 3 default purple → usar tokens caramelo.
- ❌ `Card` con `elevation` → usar borde 1px.
- ❌ Iconos genéricos para comida (🍰🥖) → usar gradientes de placeholder.
- ❌ Botón verde para acciones que no son WhatsApp.
- ❌ "Tu pedido fue creado exitosamente. Hubo un error." (mezcla afirmaciones)
- ❌ Modales de confirmación para acciones reversibles (toast + undo es mejor).
- ❌ Spinners centrados de pantalla completa → usar shimmer/skeleton.
