defmodule MyoningApiWeb.OwnerSessionOtpLimitTest do
  @moduledoc """
  The HTML login form must enforce the same layered OTP spend caps as the JSON
  API — OTP sends cost money, and the form must not be a side door around them.
  """
  use MyoningApiWeb.ConnCase

  alias MyoningApi.RateLimiter

  setup do
    # Start from a clean limiter so prior tests' counters don't bleed in.
    RateLimiter.reset_all()
    original = Application.fetch_env!(:myoning_api, :rate_limits)
    on_exit(fn -> Application.put_env(:myoning_api, :rate_limits, original) end)
    :ok
  end

  defp put_limit(key, value) do
    limits = Application.fetch_env!(:myoning_api, :rate_limits) |> Keyword.put(key, value)
    Application.put_env(:myoning_api, :rate_limits, limits)
  end

  defp post_login(conn, phone) do
    conn
    |> Plug.Conn.put_private(:plug_skip_csrf_protection, true)
    |> post(~p"/admin/login", %{"phone" => phone})
  end

  test "the form is denied once the per-IP minute cap trips", %{conn: conn} do
    put_limit(:otp_ip_per_minute, {2, 60})

    # Distinct valid phones dodge the per-phone caps; the IP cap must trip.
    assert html_response(post_login(conn, "+56990000001"), 200) =~ "Revisa tu WhatsApp"
    assert html_response(post_login(conn, "+56990000002"), 200) =~ "Revisa tu WhatsApp"
    assert html_response(post_login(conn, "+56990000003"), 200) =~ "Demasiados intentos"
  end

  test "form hits count against the same buckets as the JSON endpoint", %{conn: conn} do
    put_limit(:otp_ip_per_minute, {2, 60})

    assert html_response(post_login(conn, "+56990000004"), 200) =~ "Revisa tu WhatsApp"
    assert html_response(post_login(conn, "+56990000005"), 200) =~ "Revisa tu WhatsApp"

    # Third request through the JSON API: shared bucket -> 429.
    assert post(conn, "/api/auth/request-otp", %{"phone" => "+56990000006"}).status == 429
  end
end
