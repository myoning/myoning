# 05 · Onboarding + Editores + QR (Entrega 3)

Lo que pasa **una vez** (onboarding, configurar tienda) y lo que pasa **rara vez** (cambiar nombre, generar QR para imprimir).

## Onboarding (mobile, 4 pasos)

Vero acaba de descargar la app. Login hecho.

### Paso 1 — Nombre de tienda

- Hero: "Empezamos! ¿Cómo se llama tu tienda?"
- Input grande: "Las tortas de Vero"
- Sub-input: "tu link público:" + preview del slug `myoning.com/tortas-de-vero` (auto-generado, editable)
- CTA "Siguiente"

### Paso 2 — Cara de la tienda

- "Elige una emoji y un color"
- Grid de emojis (🧁🍰🥖🌮💇🪡🎨…)
- Paleta de 6 colores de fondo
- Preview a la derecha: cómo se va a ver el header de la tienda
- CTA "Siguiente"

### Paso 3 — Tu primer producto

- "Agrega tu primer producto. Puedes agregar más después."
- Form: foto (opcional, placeholder), nombre, precio, descripción corta
- CTA "Siguiente"

### Paso 4 — Listo!

- Hero: "Tu tienda está lista 🎉"
- Card con preview del link `myoning.com/tortas-de-vero`
- Botón grande "Compartir por WhatsApp" (verde wa)
- Botón secundario "Generar QR para imprimir"
- Botón fantasma "Ir al panel"

**Reglas:**
- Cada paso tiene "← atrás" que conserva data.
- "Saltar onboarding" en esquina superior derecha → te lleva al admin con un banner "Termina de configurar tu tienda".
- Slug se valida en backend, mostrar disponibilidad inline.

## Editor de tienda (desktop, mobile parcial)

Pantalla con form largo. Secciones:

1. **Identidad** — nombre, slug, emoji, descripción, ciudad.
2. **Apariencia** — color de fondo del header, paleta de status (A/B/C).
3. **Contacto** — WhatsApp, link a Instagram (opcional).
4. **Horarios** — días que toma pedidos, horario de retiro general.
5. **Política** — texto libre para "sobre cambios y cancelación".

Sticky CTA "Guardar cambios" en bottom (mobile) o top right (desktop).

## Editor de producto (desktop, mobile en `06-screens-admin-mobile.md`)

Layout 2 cols en desktop:

**Izquierda (60%):**

1. **Fotos** — drag & drop, primera = principal con star, hasta 5 (Pro) o 1 (Tiendita).
2. **Datos** — nombre, descripción, precio, stock.
3. **Estado** — segmented: Disponible / Por encargo / Agotado / Oculto.
4. **Variantes (Pro)** — toggle + tabla de variantes con nombre + delta de precio + default.
5. **Slots de retiro (Pro)** — toggle + selector de días + horarios.

**Derecha (40%):**

Preview en vivo de cómo se ve la card del producto en la tienda pública. Sticky a top.

Bottom: "Guardar" + "Cancelar" + "Eliminar" (peligro).

## QR + landing pública

### QR de tu tienda

Pantalla con:
- QR grande (200px) con logo myoning en el centro (versión chica)
- Slug debajo en mono: `myoning.com/tortas-de-vero`
- Botón "📥 Descargar PNG"
- Botón "🖨️ Imprimir cartel A4" → abre print dialog con cartel pre-armado
- Botón verde "Compartir por WhatsApp" → abre share sheet con link

### Cartel A4 (imprimible)

Layout vertical, alto contraste, pensado para colgar en pasillo del edificio:

- Top 30%: nombre tienda grande + emoji
- Centro 40%: QR grande + "Escanéame con la cámara"
- Bottom 30%: emoji productos + descripción corta + slug

CSS print con `@page { size: A4; margin: 0 }` y forzar colores.

### Landing del producto link directo

`myoning.com/vero/tres-leches` → te lleva directo al detalle del producto con el carrito vacío. Al cerrar el detalle, vas a la home de la tienda.

Útil para que Vero comparta un producto puntual: "miren mi nuevo lemon pie 👉 [link]".

## Cupones (editor, Pro)

Modal o pantalla:

- Código (mono, mayúsculas, auto-uppercase, ej: `MAMÁ20`)
- Tipo: % o monto fijo
- Valor
- Vencimiento (date picker)
- Uso máximo (default ilimitado)
- Aplica a: todos los productos / categorías / productos específicos
- Toggle "Activo"

Preview a la derecha del cupón troquelado tal como se va a ver en la admin list.

## Casos de borde

- Slug ocupado → mostrar disponibilidad inline en rojo + sugerir alternativa.
- Onboarding interrumpido (cierra app) → al volver, recuperar paso.
- Editor de producto: cambios sin guardar → modal "tienes cambios sin guardar" al salir.
- QR sin tienda publicada → CTA "publica tu tienda primero".
- Cupón con código duplicado → error inline.
