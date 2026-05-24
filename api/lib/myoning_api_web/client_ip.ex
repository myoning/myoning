defmodule MyoningApiWeb.ClientIP do
  @moduledoc """
  Resolve the real client IP behind the Cloudflare → nginx → Phoenix chain.

  `conn.remote_ip` is the nearest proxy (nginx), never the buyer. Cloudflare
  sets `cf-connecting-ip` to the originating client and we trust it here
  because nothing reaches Phoenix except through Cloudflare. We fall back to
  the first hop of `x-forwarded-for`, then to `remote_ip` for completeness
  (e.g. local/dev requests that skip the proxies).
  """

  import Plug.Conn, only: [get_req_header: 2]

  @doc "Best-effort client IP as a string, for use as a rate-limit key."
  def get(conn) do
    cond do
      ip = header_value(conn, "cf-connecting-ip") -> ip
      ip = forwarded_for(conn) -> ip
      true -> conn.remote_ip |> :inet.ntoa() |> to_string()
    end
  end

  defp header_value(conn, header) do
    case get_req_header(conn, header) do
      [value | _] -> trimmed_or_nil(value)
      [] -> nil
    end
  end

  # x-forwarded-for is a comma-separated list; the first entry is the client.
  defp forwarded_for(conn) do
    case get_req_header(conn, "x-forwarded-for") do
      [value | _] ->
        value
        |> String.split(",")
        |> List.first()
        |> trimmed_or_nil()

      [] ->
        nil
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
