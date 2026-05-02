import Config

# Runtime config — runs for releases too. Compile-time settings live in
# config.exs; this is for env-driven values and prod hardening.

if System.get_env("PHX_SERVER") do
  config :myoning_api, MyoningApiWeb.Endpoint, server: true
end

config :myoning_api, MyoningApiWeb.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "4000"))]

config :myoning_api, :whatsapp,
  access_token: System.get_env("WHATSAPP_ACCESS_TOKEN"),
  phone_number_id: System.get_env("WHATSAPP_PHONE_NUMBER_ID"),
  otp_template: System.get_env("WHATSAPP_OTP_TEMPLATE"),
  otp_template_language: System.get_env("WHATSAPP_OTP_TEMPLATE_LANG") || "es"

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

  config :myoning_api, MyoningApiWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    http: [
      # nginx terminates TLS and proxies to us — bind to loopback only
      # so we are never reachable directly from the public internet.
      ip: {127, 0, 0, 1},
      port: String.to_integer(System.get_env("PORT", "4100"))
    ],
    secret_key_base: secret_key_base
end
