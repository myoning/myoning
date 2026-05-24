defmodule MyoningApiWeb.Plugs.RateLimit do
  @moduledoc """
  Per-identifier fixed-window rate limiting, backed by `MyoningApi.RateLimiter`.

  Defaults to limiting by client IP (resolved via `MyoningApiWeb.ClientIP`).
  On breach it halts the connection with `429 Too Many Requests`, a clean JSON
  body, and a `Retry-After` header (seconds until the window rolls over).

  Usage in a router pipeline or scope. The `{limit, window}` pair is read at
  request time from application config so ops can tune it (per env, via
  runtime.exs) without recompiling:

      plug MyoningApiWeb.Plugs.RateLimit,
        bucket: "public_reads",
        config: [:rate_limits, :public_reads]

  Options:
    * `:bucket`  — required string prefix for the counter key (namespaces it
      against other limits).
    * `:config`  — config path (list) to a `{limit, window_seconds}` tuple read
      from `:myoning_api` at call time. Mutually exclusive with `:limit`/`:window`.
    * `:limit` / `:window` — explicit values, if you don't want config.
    * `:key_fun` — optional `(conn -> String.t())` to derive the identifier;
      defaults to the client IP.
  """

  import Plug.Conn

  alias MyoningApi.RateLimiter
  alias MyoningApiWeb.ClientIP

  def init(opts) do
    %{
      bucket: Keyword.fetch!(opts, :bucket),
      config: Keyword.get(opts, :config),
      limit: Keyword.get(opts, :limit),
      window: Keyword.get(opts, :window),
      key_fun: Keyword.get(opts, :key_fun, &ClientIP.get/1)
    }
  end

  def call(conn, %{bucket: bucket, key_fun: key_fun} = opts) do
    {limit, window} = resolve(opts)
    identifier = key_fun.(conn)

    case RateLimiter.hit({bucket, identifier}, limit, window) do
      {:allow, _count} -> conn
      {:deny, retry_after} -> reject(conn, retry_after)
    end
  end

  defp resolve(%{config: [root, key]}) do
    Application.fetch_env!(:myoning_api, root) |> Keyword.fetch!(key)
  end

  defp resolve(%{limit: limit, window: window})
       when is_integer(limit) and is_integer(window) do
    {limit, window}
  end

  @doc """
  Halt `conn` with a 429 + `Retry-After`. Public so controllers that do their
  own limiting (e.g. the OTP endpoint, which keys on the phone) can share the
  exact same response shape.
  """
  def reject(conn, retry_after_seconds) do
    conn
    |> put_resp_header("retry-after", Integer.to_string(retry_after_seconds))
    |> put_resp_content_type("application/json")
    |> send_resp(429, Jason.encode!(%{error: "rate_limited", retry_after: retry_after_seconds}))
    |> halt()
  end
end
