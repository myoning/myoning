defmodule MyoningApiWeb.ClientIPTest do
  use ExUnit.Case, async: true

  import Plug.Test
  import Plug.Conn

  alias MyoningApiWeb.ClientIP

  defp conn_with_headers(headers) do
    Enum.reduce(headers, conn(:get, "/"), fn {k, v}, c -> put_req_header(c, k, v) end)
  end

  test "prefers cf-connecting-ip over everything" do
    conn =
      conn_with_headers([
        {"cf-connecting-ip", "203.0.113.7"},
        {"x-forwarded-for", "198.51.100.1, 70.0.0.1"}
      ])

    assert ClientIP.get(conn) == "203.0.113.7"
  end

  test "falls back to the first x-forwarded-for hop" do
    conn = conn_with_headers([{"x-forwarded-for", "198.51.100.1, 70.0.0.1, 10.0.0.1"}])
    assert ClientIP.get(conn) == "198.51.100.1"
  end

  test "trims whitespace around the forwarded value" do
    conn = conn_with_headers([{"x-forwarded-for", "  198.51.100.9 ,  70.0.0.1"}])
    assert ClientIP.get(conn) == "198.51.100.9"
  end

  test "falls back to remote_ip when no proxy headers are present" do
    conn = %{conn(:get, "/") | remote_ip: {127, 0, 0, 1}}
    assert ClientIP.get(conn) == "127.0.0.1"
  end

  test "ignores a blank cf-connecting-ip and uses the next source" do
    conn =
      conn_with_headers([
        {"cf-connecting-ip", "   "},
        {"x-forwarded-for", "198.51.100.2"}
      ])

    assert ClientIP.get(conn) == "198.51.100.2"
  end
end
