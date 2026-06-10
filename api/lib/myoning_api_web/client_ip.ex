defmodule MyoningApiWeb.ClientIP do
  @moduledoc """
  Resolve the real client IP behind the Cloudflare → nginx → Phoenix chain.

  Proxy headers are only honored when the request actually came through our
  local nginx (the release binds to loopback, so the peer IS loopback in
  every legitimate deployment). Then `cf-connecting-ip` (set by Cloudflare)
  wins, falling back to `x-real-ip` (set by nginx itself, not forwardable by
  the client). The raw `x-forwarded-for` header is deliberately NOT used —
  it's the one an attacker can stuff freely to dodge per-IP rate limits.
  """

  import Plug.Conn, only: [get_req_header: 2]

  @doc "Best-effort client IP as a string, for use as a rate-limit key."
  def get(conn) do
    cond do
      not from_local_proxy?(conn) -> peer(conn)
      ip = header_value(conn, "cf-connecting-ip") -> ip
      ip = header_value(conn, "x-real-ip") -> ip
      true -> peer(conn)
    end
  end

  # The only legitimate path to Phoenix is nginx on the same host.
  defp from_local_proxy?(%{remote_ip: ip}), do: ip in [{127, 0, 0, 1}, {0, 0, 0, 0, 0, 0, 0, 1}]

  defp peer(conn), do: conn.remote_ip |> :inet.ntoa() |> to_string()

  defp header_value(conn, header) do
    case get_req_header(conn, header) do
      [value | _] -> trimmed_or_nil(value)
      [] -> nil
    end
  end

  defp trimmed_or_nil(nil), do: nil

  defp trimmed_or_nil(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end
end
