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
    # Format negotiated per request: browsers get the branded HTML pages,
    # the JSON API keeps its error shape.
    formats: [html: MyoningApiWeb.ErrorHTML, json: MyoningApiWeb.ErrorJSON],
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

# i18n. myoning launches in Chile, so Spanish is the source language: msgids in
# the code are Spanish and the `es` locale needs no catalog (it falls back to
# the msgid). Other locales (`en`, future) live in priv/gettext/<locale>. The
# active locale per request is negotiated by MyoningApiWeb.Locale.
config :gettext, :default_locale, "es"

# Staging-only owner dev-login ("enter as any demo store", no OTP). Safe
# default OFF. dev.exs/test.exs enable it locally; runtime.exs enables it for
# the staging release via ALLOW_DEV_LOGIN. Production never sets it -> stays
# false, so the dev-login route 404s there.
config :myoning_api, :allow_dev_login, false

# Staging-only "free one-click plan upgrade". Real tiers ship to prod, but
# upgrading without paying is a staging shortcut — OFF by default; prod never
# sets ALLOW_FREE_UPGRADE.
config :myoning_api, :allow_free_upgrade, false

# Public Vitrina snapshot cache TTL (ms). The directory is identical for all
# anonymous visitors; a short cache turns a connection flood into ~2 queries
# per TTL instead of 2 per mount. dev/test set 0 (always fresh).
config :myoning_api, :directory_cache_ttl_ms, 30_000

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

# Configure esbuild (the version is required)
config :esbuild,
  version: "0.21.5",
  myoning_api: [
    args:
      ~w(js/app.js --bundle --target=es2022 --outdir=../priv/static/assets/js --external:/fonts/* --external:/images/*),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)}
  ]

# Configure tailwind (the version is required)
config :tailwind,
  version: "3.4.13",
  myoning_api: [
    args: ~w(
      --config=tailwind.config.js
      --input=css/app.css
      --output=../priv/static/assets/css/app.css
    ),
    cd: Path.expand("../assets", __DIR__)
  ]

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
