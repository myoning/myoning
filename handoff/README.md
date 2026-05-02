# MyOning v2 — Handoff de Diseño para Claude Code

Carpeta autocontenida con todo lo necesario para implementar MyOning v2 en Flutter.

## Qué es MyOning

App móvil para **microemprendimientos en edificios residenciales** (panaderas, posteras, costureras, peluqueras a domicilio). El dueño de tienda es **Vero**, una pastelera que hornea desde su depto del piso 8 del edificio "Los Cuentos".

**Comprador (vecino):** abre un link `myoning.com/vero` desde el celular, ve el catálogo, agrega al carrito, presiona "Pedir por WhatsApp" → se abre WhatsApp con un mensaje pre-armado para Vero.

**Vero (dueña):** entra al admin desde su celular o escritorio. Gestiona pedidos, productos, métricas, clientes, reseñas, cupones.

**Modelo de negocio:** plan **Tiendita** (gratis, 1.000 leads/mes) y plan **Pro** (variantes de producto, slots de retiro, cupones, dominio, sin watermark).

## Cómo usar este handoff

1. **Lee primero `01-design-system.md`** — tokens de color, tipografía, escalas, componentes base.
2. **Luego `02-flutter-roadmap.md`** — orden recomendado de implementación por capas.
3. **Cada `03-XX-screens-*.md`** documenta una entrega del diseño con sus pantallas, comportamientos, casos de borde.
4. **`04-frictions.md`** lista 4 fricciones UX detectadas en el prototipo original con sus correcciones — implementarlas como mejoras de Flutter.

## Estructura de archivos

```
handoff/
├── README.md                          ← estás aquí
├── 01-design-system.md                ← tokens, tipo, color, componentes
├── 02-flutter-roadmap.md              ← qué construir primero
├── 03-screens-comprador.md            ← Entrega 1 · tienda pública + checkout
├── 04-screens-admin-desktop.md        ← Entrega 2 · admin web
├── 05-screens-onboarding-editores.md  ← Entrega 3 · onboarding + editores + QR
├── 06-screens-admin-mobile.md         ← Entrega 4 · admin mobile completo
├── 07-frictions.md                    ← 4 mejoras UX a aplicar al implementar
└── snippets/                          ← código de referencia (Dart/Flutter)
    ├── theme.dart
    ├── cart_badge.dart
    └── checkout_flow.dart
```

## Prompts sugeridos para Claude Code

Después de descomprimir el zip en la raíz de tu proyecto Flutter:

> Lee toda la carpeta `handoff/` empezando por `README.md`. Luego implementa el **theme y design system** según `01-design-system.md` — crea `lib/theme/` con colors.dart, typography.dart, spacing.dart. Muéstrame el diff antes de aplicar cualquier cambio.

> Implementa la **pantalla de tienda pública del comprador** según `03-screens-comprador.md`. Esa pantalla es la primera que ve cualquier persona que llega por link, así que es la prioridad.

> Implementa el **bottom nav de 5 tabs** del admin mobile según `06-screens-admin-mobile.md`, sección "Shell del admin". Empezá por la pantalla de Pedidos.

Trabaja **una entrega a la vez**, en sesiones separadas, con diff antes de aplicar. Eso mantiene el contexto de Claude Code enfocado y permite revisar cambios chicos.

## Idioma

Toda la copy es en **español de Chile** (formal-cercano, sin "ustedes"). Precios en **CLP** con punto como separador de miles: `$18.000`, no `$18,000` ni `$18000`. Fechas en formato `DD/MM` o `Sáb 4 de junio`.

## Brand

- **Nombre:** myoning (siempre minúsculas, sin acento, sin tilde)
- **Color primario:** caramelo `#C08A4F`
- **Tono:** cálido, doméstico, artesanal — anti-corporate, anti-saas-genérico
- **Tipografía display:** Fraunces (serif suave)
- **Tipografía UI:** Inter

Más detalles en `01-design-system.md`.
