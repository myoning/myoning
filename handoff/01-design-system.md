# 01 · Design System

Tokens, tipografía y componentes base. Implementa esto **primero**, antes de cualquier pantalla.

## Colores

```dart
// lib/theme/colors.dart
import 'package:flutter/material.dart';

class MoColors {
  // Surface
  static const cream      = Color(0xFFFBF9F5); // fondo principal
  static const creamSoft  = Color(0xFFF5F1E8); // fondo secundario / hover
  static const white      = Color(0xFFFFFFFF);

  // Brand — caramelo
  static const caramel     = Color(0xFFC08A4F); // primario, CTAs (no-WhatsApp)
  static const caramelDark = Color(0xFF9A6E3F); // hover/active
  static const caramelSoft = Color(0xFFF5E1C8); // banners, item activo, chip activo

  // Text
  static const ink       = Color(0xFF2A2A2A);
  static const inkSoft   = Color(0xFF5A5A5A);
  static const inkMuted  = Color(0xFF888888);

  // Borders
  static const border     = Color(0xFFE8E0D3);
  static const borderSoft = Color(0xFFF0E9DC);

  // Status
  static const successBg  = Color(0xFFD9FDD3);
  static const successInk = Color(0xFF1A5D2C);
  static const warnBg     = Color(0xFFFFF3CD);
  static const warnInk    = Color(0xFF6B4F00);
  static const dangerBg   = Color(0xFFFCE4E0);
  static const dangerInk  = Color(0xFFA33020);

  // WhatsApp — sagrado, no se toca
  static const wa     = Color(0xFF25D366);
  static const waDark = Color(0xFF1FB855);
}
```

**Reglas de uso:**

- `cream` = fondo de cualquier pantalla. **Nunca** blanco puro como fondo.
- `white` = solo dentro de cards o como fondo de top bars contextuales.
- `caramel` = todo CTA primario que **no** lleva a WhatsApp.
- `wa` = todo CTA que abre WhatsApp. **No usar caramelo para botones de WhatsApp** ni viceversa.
- `caramelSoft` = banners informativos, chip activo, fondo de elementos seleccionados.
- Status `successBg/successInk` para "disponible" y "listo"; `warnBg/warnInk` para "por encargo" y "agotado"; `dangerBg/dangerInk` solo para errores y "zona de peligro".

## Tipografía

```dart
// lib/theme/typography.dart
import 'package:google_fonts/google_fonts.dart';

class MoType {
  // Display — títulos, headings, hero. Calidez artesanal.
  static TextStyle display(double size, {FontWeight weight = FontWeight.w600}) =>
    GoogleFonts.fraunces(fontSize: size, fontWeight: weight, height: 1.2, letterSpacing: -0.3);

  // UI — body, labels, botones. Legibilidad neutra.
  static TextStyle ui(double size, {FontWeight weight = FontWeight.w500}) =>
    GoogleFonts.inter(fontSize: size, fontWeight: weight, height: 1.45);

  // Mono — códigos de cupón, slugs, IDs.
  static TextStyle mono(double size, {FontWeight weight = FontWeight.w500}) =>
    GoogleFonts.jetBrainsMono(fontSize: size, fontWeight: weight);
}
```

**Escala recomendada:**

| Uso | Familia | Tamaño | Peso |
|---|---|---|---|
| Hero (greeting de Vero) | display | 22–26 | 600 |
| Section title | display | 17–19 | 600 |
| Card title | ui | 14 | 600 |
| Body | ui | 13 | 500 |
| Caption / muted | ui | 11 | 500 |
| Tag uppercase | ui | 9–10 | 700, letterSpacing 1.2 |
| Precio destacado | display | 16–22 | 700 |
| Código cupón | mono | 13 | 700 |

**Mínimos mobile:** body nunca menor a 12px. Tap targets nunca menores a 44px de alto.

## Espaciado

Base **4px**. Tokens usados en todo el diseño:

```dart
class MoSp {
  static const x1  = 4.0;
  static const x2  = 8.0;
  static const x3  = 12.0;
  static const x4  = 16.0;  // padding estándar de pantalla
  static const x5  = 20.0;
  static const x6  = 24.0;
  static const x7  = 32.0;
  static const x8  = 40.0;
  static const x9  = 56.0;
  static const x10 = 72.0;
}
```

**Padding de pantalla mobile:** 16px lateral, 14px top de cards. Padding horizontal de cards: 12–14px. Gap vertical entre cards: 8px.

## Radios

```dart
class MoR {
  static const sm   = 6.0;   // chips, tags, inputs
  static const md   = 10.0;  // cards, buttons grandes
  static const lg   = 14.0;  // contenedores hero
  static const xl   = 20.0;  // sheets, modales
  static const pill = 999.0; // pills, badges redondeados
}
```

## Componentes base

### Card

Fondo `white`, borde `1px solid border` (no usar shadow), radio `md`. Sin shadow es deliberado: el look es plano-artesanal, no material-elevado.

```dart
Container(
  decoration: BoxDecoration(
    color: MoColors.white,
    border: Border.all(color: MoColors.border),
    borderRadius: BorderRadius.circular(MoR.md),
  ),
  child: ...,
)
```

### Botón primario (caramelo)

```dart
ElevatedButton(
  style: ElevatedButton.styleFrom(
    backgroundColor: MoColors.caramel,
    foregroundColor: MoColors.white,
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(MoR.md)),
    textStyle: MoType.ui(14, weight: FontWeight.w600),
  ),
  ...
)
```

### Botón WhatsApp

Idéntico al primario pero con `MoColors.wa` y un ícono de WhatsApp a la izquierda. **Solo** para "Pedir por WhatsApp" y "Compartir por WhatsApp".

### StatusBadge

Pill compacto que combina bg + ink según estado:

| status | bg | ink | label |
|---|---|---|---|
| `available` | successBg | successInk | "Disponible" |
| `lowstock` | warnBg | warnInk | "Quedan N" |
| `soldout` | warnBg | warnInk | "Agotado" |
| `oncommission` | caramelSoft | caramelDark | "Por encargo" |
| `hidden` | borderSoft | inkMuted | "Oculto" |

```dart
Container(
  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
  decoration: BoxDecoration(
    color: bg,
    borderRadius: BorderRadius.circular(MoR.pill),
  ),
  child: Text(label, style: MoType.ui(9, weight: FontWeight.w700).copyWith(
    color: ink,
    letterSpacing: 0.5,
  )),
)
```

### Avatar (iniciales)

Círculo con iniciales tipo `VG`, `CR`. Bg = `caramelSoft`, ink = `caramelDark` por default. Para clientes flagged: bg = `dangerBg`, ink = `dangerInk`.

```dart
Container(
  width: 40, height: 40,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    color: MoColors.caramelSoft,
  ),
  alignment: Alignment.center,
  child: Text('VG', style: MoType.display(13, weight: FontWeight.w700).copyWith(
    color: MoColors.caramelDark,
  )),
)
```

### ProductImage

Bloque de gradiente (placeholder editorial — **no** dibujar comida con SVG):

```dart
Container(
  width: 56, height: 56,
  decoration: BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0xFF6B4226), Color(0xFF3E2615)],
    ),
    borderRadius: BorderRadius.circular(MoR.sm),
  ),
)
```

Cuando llegue el día de subir fotos reales, este componente se reemplaza por `Image.network`. Por ahora cada producto trae un par de hex codes en su data como gradiente.

### Toggle (switch)

Switch nativo de Material 3 con `activeColor: MoColors.caramel`.

### Stars (rating)

Estrellas SVG amarillas `#E8A53C` cuando filled, `MoColors.border` cuando empty. Tamaño default 14px.

## Layout patterns

### Mobile shell

```
┌─────────────────────┐
│  TopBar (56px)      │  ← bg white, border-bottom border
├─────────────────────┤
│                     │
│  Scroll content     │  ← bg cream, padding 16
│                     │
├─────────────────────┤
│  Bottom nav (62px)  │  ← bg white, 5 items, badge en activos
└─────────────────────┘
```

### Sticky bottom CTA

Pantallas de acción (detalle de pedido, editor de producto) tienen un botón sticky al fondo, **encima** del bottom nav cuando esa pantalla no es de root nav, **dentro** del scroll cuando sí lo es.

### KPI card

Cuadradito con label small uppercase, valor grande en display, delta en verde abajo.

```
┌───────────────┐
│ Pedidos       │  ← 10px, inkMuted
│ 7             │  ← 22px, display, 700
│ +18%          │  ← 9px, successInk, 600
└───────────────┘
```

## CLP — formato de moneda

```dart
String clp(int n) {
  return '\$${n.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]}.',
  )}';
}
// clp(18000) -> '$18.000'
```

Punto como separador de miles (es-CL), no coma. Sin decimales.
