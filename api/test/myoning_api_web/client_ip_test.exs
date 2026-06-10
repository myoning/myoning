defmodule MyoningApiWeb.ClientIPTest do
  @moduledoc """
  Trust model (audit batch 3): proxy headers count ONLY when the request came
  through our local nginx (loopback peer — the release binds to loopback).
  `cf-connecting-ip` (Cloudflare) wins, then `x-real-ip` (set by nginx
  itself). Raw `x-forwarded-for` is NEVER used: it's the header an attacker
  can stuff freely to dodge per-IP rate limits.
  """
  use ExUnit.Case, async: true

  import Plug.Test
  import Plug.Conn

  alias MyoningApiWeb.ClientIP

  defp proxied_conn(headers) do
    Enum.reduce(headers, %{conn(:get, "/") | remote_ip: {127, 0, 0, 1}}, fn {k, v}, c ->
      put_req_header(c, k, v)
    end)
  end

  test "prefers cf-connecting-ip over everything" do
    conn =
      proxied_conn([
        {"cf-connecting-ip", "203.0.113.7"},
        {"x-real-ip", "198.51.100.1"}
      ])

    assert ClientIP.get(conn) == "203.0.113.7"
  end

  test "falls back to x-real-ip (set by nginx, not forwardable)" do
    conn = proxied_conn([{"x-real-ip", "198.51.100.1"}])
    assert ClientIP.get(conn) == "198.51.100.1"
  end

  test "never trusts x-forwarded-for (attacker-stuffable)" do
    conn = proxied_conn([{"x-forwarded-for", "198.51.100.1, 70.0.0.1"}])
    assert ClientIP.get(conn) == "127.0.0.1"
  end

  test "ignores a blank cf-connecting-ip and uses the next source" do
    conn =
      proxied_conn([
        {"cf-connecting-ip", "   "},
        {"x-real-ip", "198.51.100.2"}
      ])

    assert ClientIP.get(conn) == "198.51.100.2"
  end

  test "falls back to remote_ip when no proxy headers are present" do
    assert ClientIP.get(proxied_conn([])) == "127.0.0.1"
  end

  test "a direct (non-loopback) peer can't spoof via headers" do
    conn =
      %{conn(:get, "/") | remote_ip: {200, 1, 2, 3}}
      |> put_req_header("cf-connecting-ip", "9.9.9.9")

    assert ClientIP.get(conn) == "200.1.2.3"
  end
end
