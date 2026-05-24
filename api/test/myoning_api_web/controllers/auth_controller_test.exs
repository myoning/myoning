defmodule MyoningApiWeb.AuthControllerTest do
  # Not async: tweaks global rate-limit config and the singleton limiter.
  use MyoningApiWeb.ConnCase, async: false

  alias MyoningApi.RateLimiter

  setup do
    # Start from a clean limiter so prior tests' counters don't bleed in.
    RateLimiter.reset_all()
    original = Application.fetch_env!(:myoning_api, :rate_limits)
    on_exit(fn -> Application.put_env(:myoning_api, :rate_limits, original) end)
    :ok
  end

  defp put_limit(key, value) do
    limits = Application.fetch_env!(:myoning_api, :rate_limits)
    Application.put_env(:myoning_api, :rate_limits, Keyword.put(limits, key, value))
  end

  describe "POST /api/auth/request-otp rate limiting" do
    test "429 with Retry-After once the per-IP minute limit is exceeded", %{conn: conn} do
      # Allow 2 sends/minute per IP, then deny. Distinct phones avoid the
      # separate per-phone 30s guard in the Auth context.
      put_limit(:otp_ip_per_minute, {2, 60})

      assert post(conn, "/api/auth/request-otp", %{"phone" => "+56990000001"}).status == 200
      assert post(conn, "/api/auth/request-otp", %{"phone" => "+56990000002"}).status == 200

      blocked = post(conn, "/api/auth/request-otp", %{"phone" => "+56990000003"})
      assert blocked.status == 429
      assert [retry_after] = get_resp_header(blocked, "retry-after")
      assert String.to_integer(retry_after) > 0

      body = json_response(blocked, 429)
      assert body["error"] == "rate_limited"
      assert body["retry_after"] > 0
    end

    test "429 once the per-phone daily cap is exceeded", %{conn: conn} do
      put_limit(:otp_phone_per_day, {1, 86_400})
      # Keep the per-IP minute limit out of the way for this case.
      put_limit(:otp_ip_per_minute, {1_000, 60})

      # Same phone twice: the daily cap (checked before any send) trips on the
      # second attempt, so we never reach the Auth-context 30s guard.
      assert post(conn, "/api/auth/request-otp", %{"phone" => "+56990001111"}).status == 200

      blocked = post(conn, "/api/auth/request-otp", %{"phone" => "+56990001111"})
      assert blocked.status == 429
      assert [_retry_after] = get_resp_header(blocked, "retry-after")
      assert json_response(blocked, 429)["error"] == "rate_limited"
    end

    test "still 400 when phone is missing (no crash)", %{conn: conn} do
      conn = post(conn, "/api/auth/request-otp", %{})
      assert json_response(conn, 400)["error"] == "phone_required"
    end

    test "400 (not 500) when phone is a list, e.g. phone[]=x", %{conn: conn} do
      conn = post(conn, "/api/auth/request-otp", %{"phone" => ["x"]})
      assert json_response(conn, 400)["error"] == "phone_required"
    end
  end

  describe "POST /api/auth/verify-otp hardening" do
    test "400 when params are missing", %{conn: conn} do
      conn = post(conn, "/api/auth/verify-otp", %{})
      assert json_response(conn, 400)["error"] == "phone_and_code_required"
    end

    test "401 for an unknown phone (no active code)", %{conn: conn} do
      conn = post(conn, "/api/auth/verify-otp", %{"phone" => "+56999998888", "code" => "000000"})
      assert json_response(conn, 401)["error"] == "no_active_code"
    end

    test "400 (not 500) when code is a list", %{conn: conn} do
      conn = post(conn, "/api/auth/verify-otp", %{"phone" => "+56999998888", "code" => ["x"]})
      assert json_response(conn, 400)["error"] == "phone_and_code_required"
    end
  end
end
