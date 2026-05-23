defmodule MyoningApiWeb.Plugs.Cors do
  @moduledoc """
  Minimal CORS plug. Allows the same-origin Flutter web app on
  myoning.com to call /api/* without preflight pain. Same-origin in
  production thanks to the nginx setup, but during local dev the
  Flutter app may run on http://localhost:* and needs this.

  Allowlist is intentionally narrow — extending it should be a
  conscious decision.
  """
  import Plug.Conn

  @allowed_origins [
    "https://myoning.com",
    "https://www.myoning.com",
    "https://staging.myoning.com",
    "http://localhost:8080",
    "http://localhost:5000",
    "http://localhost:3000",
    "http://127.0.0.1:8080"
  ]

  def init(opts), do: opts

  def call(conn, _opts) do
    case get_req_header(conn, "origin") do
      [origin] when origin in @allowed_origins ->
        conn = put_cors_headers(conn, origin)
        if conn.method == "OPTIONS" do
          conn |> send_resp(204, "") |> halt()
        else
          conn
        end

      _ ->
        conn
    end
  end

  defp put_cors_headers(conn, origin) do
    conn
    |> put_resp_header("access-control-allow-origin", origin)
    |> put_resp_header("vary", "origin")
    |> put_resp_header("access-control-allow-methods", "GET, POST, OPTIONS")
    |> put_resp_header(
      "access-control-allow-headers",
      "content-type, accept, authorization"
    )
    |> put_resp_header("access-control-max-age", "600")
  end
end
