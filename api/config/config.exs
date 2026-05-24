# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :myoning_api,
  ecto_repos: [MyoningApi.Repo],
  generators: [timestamp_type: :utc_datetime, binary_id: true]

# Configure the endpoint
config :myoning_api, MyoningApiWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [json: MyoningApiWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: MyoningApi.PubSub,
  live_view: [signing_salt: "qp3sUbwz"]

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Rate limiting (fixed-window, ETS-backed — see MyoningApi.RateLimiter).
# Tune here; windows are in seconds. OTP sends cost money, so those limits
# are deliberately conservative and layered (per-IP, per-phone, global).
config :myoning_api, :rate_limits,
  # POST /api/auth/request-otp
  otp_ip_per_minute: {5, 60},
  otp_ip_per_hour: {30, 3600},
  otp_phone_per_day: {5, 86_400},
  otp_global_per_hour: {200, 3600},
  # Public storefront reads (per IP)
  public_reads: {60, 60}

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
