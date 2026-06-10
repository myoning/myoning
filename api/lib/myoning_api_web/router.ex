defmodule MyoningApiWeb.Router do
  use MyoningApiWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :authenticated do
    plug MyoningApiWeb.Plugs.Authenticate
  end

  # Per-IP limit for the unauthenticated buyer-side reads (scraping defense).
  # Limit/window are read from config at request time (see config.exs).
  pipeline :read_rate_limit do
    plug MyoningApiWeb.Plugs.RateLimit,
      bucket: "public_reads",
      config: [:rate_limits, :public_reads]
  end

  # Server-rendered buyer storefront (LiveView). Real HTML + links so browser
  # back/forward and SEO work natively.
  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :ensure_cart_token
    plug :fetch_live_flash
    plug :put_root_layout, html: {MyoningApiWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    # Negotiate the request locale (?lang= > session > Accept-Language > es) and
    # stash it in the session so the LiveView mount replays the same choice.
    plug MyoningApiWeb.Locale
    # The server-rendered HTML is dynamic and references content-hashed assets;
    # keep it uncached so it always points at the latest build ("always fresh").
    plug :no_store
  end

  defp no_store(conn, _opts) do
    Plug.Conn.put_resp_header(conn, "cache-control", "no-store")
  end

  # Give every browser a stable token so its shopping cart survives navigation.
  defp ensure_cart_token(conn, _opts) do
    if Plug.Conn.get_session(conn, "cart_token") do
      conn
    else
      token = Base.url_encode64(:crypto.strong_rand_bytes(12), padding: false)
      Plug.Conn.put_session(conn, "cart_token", token)
    end
  end

  scope "/", MyoningApiWeb do
    pipe_through :api

    # Health stays on /health (monitoring). Root "/" is the storefront below.
    get "/health", HealthController, :show
  end

  # Owner admin (LiveView, session auth). Declared BEFORE the buyer "/:slug"
  # catch-all so /admin/* always wins. Login is a dead controller (a LiveView
  # can't write the session cookie); the panel is gated by OwnerAuth's
  # on_mount, which redirects to /admin/login when there's no owner session.
  scope "/admin", MyoningApiWeb do
    pipe_through :browser

    get "/login", OwnerSessionController, :new
    post "/login", OwnerSessionController, :request_otp
    post "/session", OwnerSessionController, :create
    post "/dev-login", OwnerSessionController, :dev_login
    delete "/logout", OwnerSessionController, :delete

    # Legacy redirects: old Spanish admin URLs → English (renamed 2026-05-25).
    get "/entrar", OwnerSessionController, :legacy_login
    get "/nueva", OwnerSessionController, :legacy_new
    get "/:store_slug/pedidos", OwnerSessionController, :legacy_orders
    get "/:store_slug/productos", OwnerSessionController, :legacy_products
    get "/:store_slug/metricas", OwnerSessionController, :legacy_metrics
    get "/:store_slug/ajustes", OwnerSessionController, :legacy_settings

    live_session :admin,
      on_mount: [{MyoningApiWeb.Locale, :set_locale}, {MyoningApiWeb.OwnerAuth, :ensure_owner}] do
      live "/", Admin.DashboardLive, :index
      live "/new", Admin.OnboardingLive, :new
      live "/:store_slug/orders", Admin.OrdersLive, :index
      live "/:store_slug/products", Admin.ProductsLive, :index
      live "/:store_slug/reviews", Admin.ReviewsLive, :index
      live "/:store_slug/metrics", Admin.MetricsLive, :index
      live "/:store_slug/settings", Admin.SettingsLive, :index
    end
  end

  scope "/", MyoningApiWeb do
    pipe_through :browser

    # Crawler index of the public pages. Literal route — before "/:slug".
    get "/sitemap.xml", SitemapController, :index

    # One live_session for the whole public side so locale (set by the Locale
    # plug, replayed here from the session) is consistent across navigation.
    live_session :public, on_mount: [{MyoningApiWeb.Locale, :set_locale}] do
      live "/hello", PageLive
      # Public buyer storefront. The catch-all `/:slug` must stay LAST so literal
      # routes (and the /api, /health scopes above) win first.
      live "/", DirectoryLive
      live "/stores", DirectoryLive
      # Buyer's own order history (per device, no account). Literal — before "/:slug".
      live "/orders", MyOrdersLive
      # Grouping pages (a comuna or a category). Declared before "/:slug" so the
      # literal "category" segment wins; the slug is the grouping, not a store.
      live "/category/:slug", DirectoryLive, :category
      live "/:slug", StorefrontLive
      live "/:slug/cart", CartLive
      live "/:slug/p/:id", ProductLive
    end
  end

  scope "/api", MyoningApiWeb do
    pipe_through [:api, :read_rate_limit]

    # Public buyer-side reads
    get "/stores/:slug", StoreController, :show
    get "/stores/:slug/products", StoreController, :products
    get "/stores/:slug/reviews", StoreController, :reviews
    get "/stores/:slug/available", StoreController, :slug_available
  end

  scope "/api", MyoningApiWeb do
    pipe_through :api

    # Auth (public — these mint the JWT). OTP rate limiting is enforced in the
    # controller, where the (normalized) phone is available for the per-phone
    # daily cap alongside the per-IP and global ceilings.
    post "/auth/request-otp", AuthController, :request_otp
    post "/auth/verify-otp", AuthController, :verify_otp
  end

  scope "/api", MyoningApiWeb do
    pipe_through [:api, :authenticated]

    # Owner-only
    get "/auth/me", AuthController, :me
    get "/owner/me", OwnerController, :me
    get "/owner/stores", OwnerStoreController, :index
    post "/owner/stores", OwnerStoreController, :create
    get "/owner/stores/:store_id/products", OwnerStoreController, :products
    post "/owner/stores/:store_id/products", OwnerStoreController, :create_product
    patch "/owner/stores/:store_id/products/:id", OwnerStoreController, :update_product
    delete "/owner/stores/:store_id/products/:id", OwnerStoreController, :delete_product
    patch "/owner/stores/:store_id", OwnerStoreController, :update_store
  end

  if Application.compile_env(:myoning_api, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through [:fetch_session, :protect_from_forgery]
      live_dashboard "/dashboard", metrics: MyoningApiWeb.Telemetry
    end
  end
end
