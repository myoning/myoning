# myoning

> Plataforma de catálogos digitales para microemprendimientos vecinales.
> No es un marketplace — myoning nunca toca dinero.

Vero hornea tortas en su departamento. Le manda un link a sus vecinos
(`myoning.com/vero`). Ellos abren, eligen, presionan **Pedir por WhatsApp**
y la conversación sigue afuera de la app.

## Stack

- **Phoenix 1.8 + LiveView** (Elixir) — buyer storefront, owner admin, JSON API
- **PostgreSQL** · **Tailwind v3** (design tokens mirror the original Flutter DS)
- **Gettext i18n** — Spanish (CL) is the default/source language; English via
  `Accept-Language` / `?lang=`
- Phone-OTP auth over WhatsApp Cloud API; orders hand off to `wa.me` links
- The legacy **Flutter** app (repo root: `lib/`, `web/`, …) is retired — frozen
  at tag `flutter-final`, kept only as the prod rollback reference

Everything lives in [`api/`](api/). Live envs: **myoning.com** (prod) and
**staging.myoning.com** — same codebase; staging-only features are env-gated
(`ALLOW_DEV_LOGIN`, `ALLOW_FREE_UPGRADE`, `WA_OVERRIDE_PHONE`; prod never sets
them).

## Run (no local Elixir needed)

```powershell
docker compose -f api/compose.yaml up -d
docker compose -f api/compose.yaml exec -T test mix test        # suite
docker compose -f api/compose.yaml exec dev mix phx.server      # http://localhost:4000
```

## Deploy

```powershell
./bin/deploy-api.ps1 staging
./bin/deploy-api.ps1 prod
```

Tar-over-ssh to the Hetzner VPS; the release is built **on the VPS** so OTP
versions match. Runs the test suite first, never touches the remote `.env*`,
and smokes `/health`. Old Flutter-era scripts live in [`bin/legacy/`](bin/legacy/README.md)
— do not run them. nginx reference copies: [`ops/nginx/`](ops/nginx/README.md).

## Project rules

- [`CLAUDE.md`](CLAUDE.md) — reglas del proyecto (idioma English-first, i18n,
  scope discipline)
- [`STATE.md`](STATE.md) — snapshot vivo (qué está hecho, qué bloquea)
- [`handoff/`](handoff/README.md) — design system + roadmap fuente (Flutter-era,
  sigue siendo la referencia visual)

## License

Privado. Todos los derechos reservados.
