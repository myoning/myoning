# myoning

> Plataforma de catálogos digitales para microemprendimientos vecinales.
> No es un marketplace — myoning nunca toca dinero.

Vero hornea tortas en su departamento. Le manda un link a sus vecinos
(`myoning.com/vero`). Ellos abren, eligen, presionan **Pedir por WhatsApp**
y la conversación sigue afuera de la app.

## Stack

- **Flutter** stable (`3.41+`), Dart `3.11+`
- `flutter_riverpod` · state
- `go_router` · deep linking
- `google_fonts` · Fraunces · Inter · JetBrains Mono
- `cached_network_image` · `shimmer` · `qr_flutter` · `url_launcher`

Backend, auth y WhatsApp Business son **TBD** (mocked / stubbed) — ver
[`STATE.md`](STATE.md).

## Run

```bash
flutter pub get
flutter run -d chrome              # web
flutter run                        # mobile (current device)
flutter test                       # unit + widget tests
flutter analyze                    # lint
flutter build web --release        # production bundle
```

Ruta interesante para abrir en web: `/` (splash), `/vero` (storefront demo),
`/admin` (admin mobile UI con datos mockeados).

## Deploy

Web build se sirve desde el VPS Hetzner (`<VPS_IP>`) bajo `myoning.com`.
Ver [`STATE.md`](STATE.md) para el estado del deploy.

## Project rules

- [`CLAUDE.md`](CLAUDE.md) — reglas del proyecto + mantra
  "Always fresh, never blank"
- [`STATE.md`](STATE.md) — snapshot vivo (qué está hecho, qué bloquea)
- [`handoff/`](handoff/README.md) — design system + roadmap fuente

## License

Privado. Todos los derechos reservados.
