import Config

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :myoning_api, MyoningApi.Repo,
  username: "postgres",
  password: "postgres",
  hostname: System.get_env("DB_HOST") || "localhost",
  database: "myoning_api_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :myoning_api, MyoningApiWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "XI4NcyA+UhL/hhT9HiV85jYbT70tizCztQlwZfw3Y9Tw3h8KdgGDHn84NJB56E1m",
  server: false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true

# WhatsApp delivery: stub during tests, never hits Meta.
config :myoning_api, :whatsapp_impl, MyoningApi.WhatsappStub

# Rate limits are effectively disabled by default in tests so feature tests
# aren't throttled by shared, async traffic against one in-memory window.
# The dedicated rate-limit tests drive the limiter directly (explicit args) or
# temporarily lower these via Application.put_env.
config :myoning_api, :rate_limits,
  otp_ip_per_minute: {1_000_000, 60},
  otp_ip_per_hour: {1_000_000, 3600},
  otp_phone_per_day: {1_000_000, 86_400},
  otp_global_per_hour: {1_000_000, 3600},
  public_reads: {1_000_000, 60}

# Exercise the SOLO-STG dev-login by default; a dedicated test flips it off to
# assert the production guard (404).
config :myoning_api, :allow_dev_login, true
config :myoning_api, :allow_free_upgrade, true

# Directory cache off: tests insert stores and must see them immediately.
config :myoning_api, :directory_cache_ttl_ms, 0

# Order notifications: run inline (deterministic) and with a fake template
# so the dispatch path is exercised; the stub never hits the network.
config :myoning_api, :notify_inline, true
config :myoning_api, :whatsapp, order_template: "test_order_tpl"
