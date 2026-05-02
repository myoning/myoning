# API Contracts — myoning

Source of truth for every endpoint that connects the Flutter client to the
Phoenix backend. Each endpoint must be documented in three places (per
global rule):

1. This file.
2. A comment block above the Phoenix controller action.
3. A comment block above the client call site (Dio call).

If you add, change, or remove an endpoint, update **all three** in the same
commit. If you spot a drift (one place updated, others not), fix the drift
before merging anything else.

Base URL prod: `https://api.myoning.com`
Base URL dev:  `http://127.0.0.1:4100` (Phoenix server)

## get-stores-slug

```
GET /api/stores/:slug
```

- **Auth**: none (public buyer-side).
- **Body**: none.
- **Path params**:
  - `slug` (string) — store public slug, e.g. `vero`.
- **Response 200**:
  ```json
  {
    "data": {
      "id": "uuid",
      "slug": "vero",
      "name": "Las tortas de Vero",
      "emoji": "🍰",
      "description": "...",
      "city": "Providencia",
      "building": "Edificio Los Cuentos",
      "whatsapp_phone": "+56912345678",
      "rating": 4.9,
      "review_count": 148,
      "sales_count": 412,
      "years_active": 2,
      "bg_color": "#F5E1C8",
      "is_paused": false,
      "leads_used": 248,
      "leads_cap": 1000,
      "opening_days": ["mar", "mie", "jue", "vie", "sab"],
      "pickup_hours": "17:00 a 20:00",
      "policy": "...",
      "bio": "..."
    }
  }
  ```
- **Response 404**: `{"error": "not_found", "slug": "..."}`
- **Server**: [`StoreController.show/2`](api/lib/myoning_api_web/controllers/store_controller.ex)
- **Client**: [`HttpStoreRepository.getStore`](lib/data/repositories/http_store_repository.dart)

## get-stores-slug-products

```
GET /api/stores/:slug/products
```

- **Auth**: none.
- **Body**: none.
- **Response 200**:
  ```json
  {
    "data": [
      {
        "id": "uuid",
        "name": "Tres leches de chocolate",
        "description": "...",
        "price": 18000,
        "stock": 5,
        "status": "available | lowstock | soldout | oncommission | hidden",
        "image_url": null,
        "gradient": ["#6B4226", "#3E2615"],
        "position": 1,
        "visible": true,
        "variants": [
          {
            "id": "uuid",
            "name": "Mediana",
            "price_delta": 0,
            "is_default": true,
            "in_stock": true,
            "position": 2
          }
        ],
        "pickup_slots": [
          {
            "id": "uuid",
            "day_label": "Sáb 31 may",
            "hours": "17:00–19:00",
            "available": true,
            "position": 3
          }
        ]
      }
    ]
  }
  ```
- **Server**: [`StoreController.products/2`](api/lib/myoning_api_web/controllers/store_controller.ex)
- **Client**: [`HttpStoreRepository.getProducts`](lib/data/repositories/http_store_repository.dart)

## get-stores-slug-available

```
GET /api/stores/:slug/available
```

- **Auth**: none.
- **Body**: none.
- **Response 200**: `{"slug": "...", "available": true|false}`. Returns
  `false` for malformed slugs (length < 2, uppercase, etc.) and slugs
  already in use.
- **Server**: [`StoreController.slug_available/2`](api/lib/myoning_api_web/controllers/store_controller.ex)
- **Client**: [`OwnerApi.slugAvailable`](lib/services/owner_api.dart)

## get-stores-slug-reviews

```
GET /api/stores/:slug/reviews
```

- **Auth**: none.
- **Body**: none.
- **Response 200**:
  ```json
  {
    "data": [
      {
        "id": "uuid",
        "author_name": "Camila Rojas",
        "author_initials": "CR",
        "rating": 5,
        "text": "...",
        "placed_at": "2026-04-28T...Z",
        "product_name": "Tres leches de chocolate",
        "reply": "Gracias Cami, te quiero ❤️"
      }
    ]
  }
  ```
- **Server**: [`StoreController.reviews/2`](api/lib/myoning_api_web/controllers/store_controller.ex)
- **Client**: [`HttpStoreRepository.getReviews`](lib/data/repositories/http_store_repository.dart)

## health (infra)

```
GET /
GET /health
```

Open, no auth, returns service liveness JSON. Used by ops only.

- **Server**: [`HealthController.show/2`](api/lib/myoning_api_web/controllers/health_controller.ex)

## Conventions

- All responses are JSON. The buyer-side payloads are wrapped in a
  top-level `data` field (collection or object).
- Money values are integers in CLP (no decimals).
- Colors are `#RRGGBB` strings; the client converts to ARGB.
- Datetimes are ISO 8601 UTC.
- IDs are UUID v4.
- 404 means the resource doesn't exist for that public path. Errors use
  `{"error": "..."}` shape; validation errors add `{"details": {...}}`.

## post-auth-request-otp

```
POST /api/auth/request-otp
```

- **Auth**: none.
- **Body**: `{"phone": "+56..."}` (E.164).
- **Response 200**: `{"status": "sent"}`. Code is delivered as a
  WhatsApp text by Meta Cloud API. 5-minute expiry, max 5 attempts,
  rate-limited to one request per phone per 30 seconds.
- **Response 422**: `{"error": "invalid_phone"}`.
- **Response 429**: `{"error": "rate_limited"}`.
- **Response 502**: `{"error": "whatsapp_failed", "details": "..."}`.
- **Server**: [`AuthController.request_otp/2`](api/lib/myoning_api_web/controllers/auth_controller.ex)
- **Client**: [`AuthService.requestOtp`](lib/services/auth_service.dart)

## post-auth-verify-otp

```
POST /api/auth/verify-otp
```

- **Auth**: none.
- **Body**: `{"phone": "+56...", "code": "123456"}`.
- **Response 200**:
  ```json
  {
    "token": "eyJhbGciOi...",
    "owner": { "id": "uuid", "phone_e164": "+56...", "display_name": null }
  }
  ```
  Token is HS256, signed with `JWT_SECRET`, 90-day expiry. Client
  stores it in `shared_preferences` under `auth_token`.
- **Response 401**: `{"error": "invalid_code" | "no_active_code"}`.
- **Response 429**: `{"error": "too_many_attempts"}`.
- **Server**: [`AuthController.verify_otp/2`](api/lib/myoning_api_web/controllers/auth_controller.ex)
- **Client**: [`AuthService.verifyOtp`](lib/services/auth_service.dart)

## get-auth-me

```
GET /api/auth/me
```

- **Auth**: Bearer JWT.
- **Response 200**: `{"owner": { ... }}`. Used to validate a stored
  token at app start.
- **Response 401**: `{"error": "unauthorized"}`.
- **Server**: [`AuthController.me/2`](api/lib/myoning_api_web/controllers/auth_controller.ex)
- **Client**: [`AuthService.build`](lib/services/auth_service.dart)

## get-owner-me

```
GET /api/owner/me
```

- **Auth**: Bearer JWT.
- **Body**: none.
- **Response 200**:
  ```json
  {
    "owner": { "id": "uuid", "phone_e164": "+56...", "display_name": null },
    "stores": [
      {
        "id": "uuid", "slug": "vero", "name": "...", ...,
        "product_count": 1
      }
    ]
  }
  ```
  Single round-trip used by the admin shell on first paint. Empty
  array means "no store yet" → the client renders the create-first
  state.
- **Server**: [`OwnerController.me/2`](api/lib/myoning_api_web/controllers/owner_controller.ex)
- **Client**: [`OwnerApi.loadMe`](lib/services/owner_api.dart)

## get-owner-stores-products

```
GET /api/owner/stores/:store_id/products
```

- **Auth**: Bearer JWT, owner must own the store.
- **Response 200**: `{"data": [...products...]}`.
- **Response 403**: `{"error": "forbidden"}`.
- **Server**: [`OwnerStoreController.products/2`](api/lib/myoning_api_web/controllers/owner_store_controller.ex)
- **Client**: [`OwnerApi.listProducts`](lib/services/owner_api.dart)

## post-owner-stores

```
POST /api/owner/stores
```

- **Auth**: Bearer JWT.
- **Body**: subset of Store fields. Required: `slug`, `name`. Optional:
  `emoji`, `description`, `city`, `building`, `bg_color`, etc. If
  `whatsapp_phone` is omitted, the server uses the authenticated owner's
  phone — the whole point of phone auth.
- **Response 201**: `{"data": { ... store ... }}`.
- **Response 422**: `{"error": "invalid", "details": { ... }}` (slug
  collision, format violation, etc).
- **Server**: [`OwnerStoreController.create/2`](api/lib/myoning_api_web/controllers/owner_store_controller.ex)
- **Client**: [`OwnerApi.createStore`](lib/services/owner_api.dart)

## post-owner-stores-products

```
POST /api/owner/stores/:store_id/products
```

- **Auth**: Bearer JWT, owner must own the store.
- **Body**: `{"name": "...", "price": 18000, "description": "...",
  "gradient": ["#...", "#..."]}`.
- **Response 201**: `{"data": {"id": "uuid", "name": "...", "price": 18000}}`.
- **Response 403**: `{"error": "forbidden"}` if the store belongs to
  someone else.
- **Server**: [`OwnerStoreController.create_product/2`](api/lib/myoning_api_web/controllers/owner_store_controller.ex)
- **Client**: [`OwnerApi.createProduct`](lib/services/owner_api.dart)

## Pending (no contract yet)

- Owner-side reads (orders, customers, open carts, metrics).
- Update / delete endpoints for stores and products.
- Real-time order notifications to Vero.
- Production WhatsApp number (replaces the Meta test number) +
  AUTHENTICATION-category template instead of free-form text for OTPs.

These will be added in subsequent sprints with the same three-places rule.
