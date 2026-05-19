# Research: Kotlin Multiplatform como alternativa al stack de MyOning

> Memo estratégico para Samuel. NO es documentación técnica del producto —
> es una evaluación de decisión de stack. Investigado 2026-05-19.

## TL;DR

**No reescribir MyOning a KMP.** KMP es tecnología seria y madura, pero para
la situación concreta de MyOning no resuelve la debilidad real (storefront
web público), no reemplaza el backend Phoenix, y el costo/riesgo de reescribir
un producto recién desbloqueado y vivo no se justifica. Hay un nicho donde sí
serviría — el admin owner como app móvil nativa futura — pero es una pieza
opcional, no "reemplazar todo".

## Estado real de KMP en 2026

- **Stable / production-ready:** Android, iOS, desktop. iOS stable desde 2025.
  En prod: Google Docs iOS, Netflix, Cash App. Adopción 7%→23% en 2025.
- **Web (Kotlin/WASM): sigue en BETA.** Beta desde sept-2025 (CMP 1.9.0). Sin
  fecha de stable. Releases 1.10 (ene-26) y 1.11 (may-26) mejoran iOS y touch
  web, pero web no se estabiliza aún.
- **Filosofía:** comparte lógica de negocio, UI nativa por plataforma (o
  Compose MP para UI compartida). No es "un solo codebase para todo" estilo
  Flutter/Dart.

## El punto que define la decisión para MyOning

El buyer flow es **web público** (`myoning.com/<slug>`, se llega por link
compartido). Ahí importa SEO, preview de link y first-paint.

- Flutter web ya es débil ahí (canvas, no HTML semántico → mal SEO/preview).
- **Compose MP Web tiene la MISMA debilidad** (también canvas) **y es menos
  maduro** (Beta vs Flutter web stable). JetBrains mismo recomienda JS sobre
  Wasm para sitios de contenido que priorizan carga inicial.
- **Conclusión:** migrar a KMP/Compose-web NO arregla el mayor dolor web — lo
  deja igual o peor. El fix real del storefront (si es dolor) es
  server-render / HTML para esa ruta pública, **independiente** de Flutter vs
  KMP. Proyecto chico y aparte, no una reescritura.

## Lo que KMP NO reemplaza

KMP reemplaza la capa cliente. El backend es Phoenix/Elixir y funciona. El
equivalente sería reescribirlo en Ktor: costo puro, cero beneficio.

## Dónde SÍ serviría KMP

Único caso real: cuando el **admin del owner** pase de web mobile-first a app
móvil nativa de verdad (está en el Horizon de `STATE.md`). Ahí KMP (lógica
compartida + UI nativa) o Compose MP daría feel más nativo que Flutter.
Justifica evaluar KMP *para ese módulo*, no reescribir lo vivo.

## Costo/riesgo vs necesidad actual

Producto vivo, blocker #1 recién desbloqueado (2026-05-15), dev solo. Dolores
reales actuales (`STATE.md`): lecturas owner-side del admin sin cablear, SEO
del storefront. Ninguno lo resuelve KMP. Reescribir el stack pausaría meses de
producto para ganar "feel nativo" que el producto aún no necesita. Choca con
el criterio del dueño: evitar dead-ends, calidad > velocidad.

## Google I/O 2026

Al 2026-05-19 no hay anuncio-bomba que cambie el cálculo. Trayectoria desde
I/O'25 + releases: Google metiendo KMP en Jetpack (Room/ViewModel/DataStore
stable), Compose web madurando (sigue Beta), iOS más nativo. Evolución, no
cambio de paradigma. PENDIENTE: Samuel iba a pasar la fuente/anuncio concreto
que le llamó la atención para evaluarlo con el dato en mano.

## Recomendación concreta

1. No reescribir. Seguir en Flutter para lo vivo.
2. Si SEO/first-paint del storefront es dolor real → mini-proyecto aparte de
   server-render para esa ruta pública (stack-agnóstico, alto ROI).
3. KMP/Compose MP → evaluar sólo si/cuando el admin owner sea app móvil
   nativa seria, y sólo para ese módulo.
4. Foco real ahora: lecturas owner-side del admin.

## Fuentes

- https://kotlinlang.org/docs/multiplatform/supported-platforms.html
- https://blog.jetbrains.com/kotlin/2025/09/compose-multiplatform-1-9-0-compose-for-web-beta/
- https://blog.jetbrains.com/kotlin/2026/05/compose-multiplatform-1-11-0/
- https://android-developers.googleblog.com/2025/05/android-kotlin-multiplatform-google-io-kotlinconf-2025.html
- https://www.kmpship.app/blog/kotlin-wasm-and-compose-web-2025
- https://www.luciq.ai/blog/flutter-vs-kotlin-mutliplatform-guide
- https://volpis.com/blog/kotlin-multiplatform-vs-flutter/
