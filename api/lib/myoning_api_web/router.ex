defmodule MyoningApiWeb.Router do
  use MyoningApiWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :authenticated do
    plug MyoningApiWeb.Plugs.Authenticate
  end

  scope "/", MyoningApiWeb do
    pipe_through :api

    get "/", HealthController, :show
    get "/health", HealthController, :show
  end

  scope "/api", MyoningApiWeb do
    pipe_through :api

    # Public buyer-side reads
    get "/stores/:slug", StoreController, :show
    get "/stores/:slug/products", StoreController, :products
    get "/stores/:slug/reviews", StoreController, :reviews
    get "/stores/:slug/available", StoreController, :slug_available

    # Auth (public — these mint the JWT)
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
