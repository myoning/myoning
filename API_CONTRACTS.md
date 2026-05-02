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

## Pending (no contract yet)

- Owner-side reads (orders, customers, open carts, metrics).
- Owner write endpoints (CRUD on stores/products/variants).
- Owner auth (magic link or other).
- Real-time order notifications to Vero.

These will be added in subsequent sprints with the same three-places rule.
