defmodule MyoningApiWeb.Plugs.RateLimitTest do
  use ExUnit.Case, async: true

  import Plug.Test
  import Plug.Conn

  alias MyoningApiWeb.Plugs.RateLimit

  # Unique per test so concurrent async tests don't share a window.
  defp uniq_bucket, do: "plug-test-#{System.unique_integer([:positive])}"

  defp call(opts, headers \\ [{"cf-connecting-ip", "203.0.113.50"}]) do
    conn =
      Enum.reduce(headers, conn(:get, "/"), fn {k, v}, c -> put_req_header(c, k, v) end)

    RateLimit.call(conn, RateLimit.init(opts))
  end

  test "passes the connection through while under the limit" do
    bucket = uniq_bucket()
    conn = call(bucket: bucket, limit: 2, window: 60)
    refute conn.halted
  end

  test "halts with 429, a clean JSON body, and Retry-After once over the limit" do
    bucket = uniq_bucket()
    ip = [{"cf-connecting-ip", "203.0.113.51"}]

    refute call([bucket: bucket, limit: 1, window: 60], ip).halted
    conn = call([bucket: bucket, limit: 1, window: 60], ip)

    assert conn.halted
    assert conn.status == 429
    assert get_resp_header(conn, "retry-after") != []
    assert [retry_after] = get_resp_header(conn, "retry-after")
    assert String.to_integer(retry_after) > 0

    body = Jason.decode!(conn.resp_body)
    assert body["error"] == "rate_limited"
    assert body["retry_after"] > 0
  end

  test "limits per identifier (different IPs get independent counters)" do
    bucket = uniq_bucket()

    refute call([bucket: bucket, limit: 1, window: 60], [{"cf-connecting-ip", "1.1.1.1"}]).halted
    # Same bucket, different IP — fresh counter.
    refute call([bucket: bucket, limit: 1, window: 60], [{"cf-connecting-ip", "2.2.2.2"}]).halted
    # First IP again — now over its own limit.
    assert call([bucket: bucket, limit: 1, window: 60], [{"cf-connecting-ip", "1.1.1.1"}]).halted
  end

  test "resolves {limit, window} from a config path at call time" do
    bucket = uniq_bucket()
    key = :"rate_limit_test_#{System.unique_integer([:positive])}"
    Application.put_env(:myoning_api, key, foo: {1, 60})
    on_exit(fn -> Application.delete_env(:myoning_api, key) end)

    opts = [bucket: bucket, config: [key, :foo]]
    refute call(opts).halted
    assert call(opts).halted
  end
end
