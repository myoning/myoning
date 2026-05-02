defmodule MyoningApiWeb.Router do
  use MyoningApiWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
    plug MyoningApiWeb.Plugs.Cors
  end

  scope "/", MyoningApiWeb do
    pipe_through :api

    get "/", HealthController, :show
    get "/health", HealthController, :show
  end

  scope "/api", MyoningApiWeb do
    pipe_through :api

    get "/stores/:slug", StoreController, :show
    get "/stores/:slug/products", StoreController, :products
    get "/stores/:slug/reviews", StoreController, :reviews
  end

  if Application.compile_env(:myoning_api, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through [:fetch_session, :protect_from_forgery]
      live_dashboard "/dashboard", metrics: MyoningApiWeb.Telemetry
    end
  end
end
