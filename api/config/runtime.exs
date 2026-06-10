import Config

# Runtime config — runs for releases too. Compile-time settings live in
# config.exs; this is for env-driven values and prod hardening.

if System.get_env("PHX_SERVER") do
  config :myoning_api, MyoningApiWeb.Endpoint, server: true
end

config :myoning_api, MyoningApiWeb.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "4000"))]

# Only keys with an actual value are set, so an absent env var never
# DEGRADES config layered earlier (test.exs stubs a fake order template;
# runtime running for :test too must not nil it out).
whatsapp_env =
  [
    access_token: System.get_env("WHATSAPP_ACCESS_TOKEN"),
    phone_number_id: System.get_env("WHATSAPP_PHONE_NUMBER_ID"),
    otp_template: System.get_env("WHATSAPP_OTP_TEMPLATE"),
    otp_template_language: System.get_env("WHATSAPP_OTP_TEMPLATE_LANG"),
    # New-order notification to the store owner. DORMANT until a UTILITY
    # template is approved in Meta BM and this is set (see Whatsapp moduledoc).
    order_template: System.get_env("WHATSAPP_ORDER_TEMPLATE"),
    order_template_language: System.get_env("WHATSAPP_ORDER_TEMPLATE_LANG")
  ]
  |> Enum.reject(fn {_k, v} -> is_nil(v) end)

config :myoning_api, :whatsapp, whatsapp_env

# Buyer-order WhatsApp override. When set (staging only), every storefront
# "Pedir por WhatsApp" link routes to this number instead of the store's own,
# so the team can test the order flow end-to-end. Unset in prod -> real stores.
config :myoning_api, :wa_override_phone, System.get_env("WA_OVERRIDE_PHONE")

# Staging-only owner dev-login. Off unless ALLOW_DEV_LOGIN is truthy; the prod
# release never sets it (config.exs default false), so dev-login 404s in prod.
if System.get_env("ALLOW_DEV_LOGIN") in ~w(true 1) do
  config :myoning_api, :allow_dev_login, true
end

# Staging-only free plan upgrade (one click, no charge). Prod never sets it, so
# the upgrade buttons never render and the handler no-ops there.
if System.get_env("ALLOW_FREE_UPGRADE") in ~w(true 1) do
  config :myoning_api, :allow_free_upgrade, true
end

# Where owner-uploaded product photos are written. On staging/prod this points
# at a persistent directory nginx serves at /uploads (survives redeploys);
# unset in dev/test -> defaults to priv/static/uploads.
if dir = System.get_env("UPLOADS_DIR") do
  config :myoning_api, :uploads_dir, dir
end

# JWT secret — fail loud in production if missing. Dev/test get a fixed
# string so tests can run without env setup; never used by the release.
if config_env() == :prod do
  config :myoning_api,
    jwt_secret:
      System.get_env("JWT_SECRET") ||
        raise(
          "JWT_SECRET env var is missing. Generate one (>= 32 bytes) and set it in .env.prod."
        )
else
  config :myoning_api,
    jwt_secret:
      "dev-only-jwt-secret-do-not-use-in-prod-this-string-is-just-for-local-runs-and-tests"
end

if config_env() == :prod do
  database_url =
    System.get_env("DATABASE_URL") ||
      raise """
      environment variable DATABASE_URL is missing.
      For example: ecto://USER:PASS@HOST/DATABASE
      """

  if System.get_env("WHATSAPP_ACCESS_TOKEN") in [nil, ""] do
    raise "WHATSAPP_ACCESS_TOKEN env var is missing in production."
  end

  maybe_ipv6 = if System.get_env("ECTO_IPV6") in ~w(true 1), do: [:inet6], else: []

  config :myoning_api, MyoningApi.Repo,
    url: database_url,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "10"),
    socket_options: maybe_ipv6

  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  host = System.get_env("PHX_HOST") || "example.com"

  config :myoning_api, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  # LiveView websocket origin allowlist. The app answers on more than one
  # public host (myoning.com apex + api.myoning.com for the legacy JSON API),
  # and check_origin's default (the url host only) silently kills every
  # LiveView interaction on the other hosts — the page dead-renders fine but
  # the socket gets 403, so buttons do nothing. CHECK_ORIGINS is a
  # comma-separated list; default covers the canonical host + www.
  check_origins =
    case System.get_env("CHECK_ORIGINS") do
      nil -> ["https://#{host}", "https://www.#{host}"]
      raw -> raw |> String.split(",", trim: true) |> Enum.map(&String.trim/1)
    end

  config :myoning_api, MyoningApiWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    check_origin: check_origins,
    http: [
      # nginx terminates TLS and proxies to us — bind to loopback only
      # so we are never reachable directly from the public internet.
      ip: {127, 0, 0, 1},
      port: String.to_integer(System.get_env("PORT", "4100"))
    ],
    secret_key_base: secret_key_base
end
