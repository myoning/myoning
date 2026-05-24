defmodule MyoningApiWeb.AuthController do
  @moduledoc """
  POST /api/auth/request-otp — kicks off WhatsApp OTP delivery.
  POST /api/auth/verify-otp  — exchanges code for a JWT.

  Auth: none (these are the endpoints that mint auth).
  Contract: API_CONTRACTS.md#post-auth-request-otp / #post-auth-verify-otp
  Used by: Flutter `AuthService` (login flow).
  """
  use MyoningApiWeb, :controller

  require Logger

  alias MyoningApi.Auth
  alias MyoningApi.RateLimiter
  alias MyoningApiWeb.ClientIP
  alias MyoningApiWeb.Plugs.RateLimit

  def request_otp(conn, %{"phone" => phone}) when is_binary(phone) do
    case check_otp_limits(conn, phone) do
      {:deny, retry_after} ->
        RateLimit.reject(conn, retry_after)

      :ok ->
        send_otp(conn, phone)
    end
  end

  def request_otp(conn, _),
    do: conn |> put_status(:bad_request) |> json(%{error: "phone_required"})

  defp send_otp(conn, phone) do
    case Auth.request_otp(phone) do
      {:ok, :sent} ->
        json(conn, %{status: "sent"})

      {:error, :invalid_phone} ->
        conn |> put_status(:unprocessable_entity) |> json(%{error: "invalid_phone"})

      {:error, :rate_limited} ->
        conn |> put_status(:too_many_requests) |> json(%{error: "rate_limited"})

      {:error, {:whatsapp, reason}} ->
        # Don't leak the upstream error shape to clients; log it for ops.
        Logger.error("WhatsApp OTP delivery failed: #{inspect(reason)}")
        conn |> put_status(:bad_gateway) |> json(%{error: "whatsapp_failed"})

      other ->
        Logger.error("request_otp got unexpected return: #{inspect(other)}")
        conn |> put_status(:unprocessable_entity) |> json(%{error: "request_failed"})
    end
  end

  def verify_otp(conn, %{"phone" => phone, "code" => code})
      when is_binary(phone) and is_binary(code) do
    case Auth.verify_otp(phone, code) do
      {:ok, owner, jwt} ->
        json(conn, %{
          token: jwt,
          owner: %{
            id: owner.id,
            phone_e164: owner.phone_e164,
            display_name: owner.display_name
          }
        })

      {:error, :no_active_code} ->
        conn |> put_status(:unauthorized) |> json(%{error: "no_active_code"})

      {:error, :invalid_code} ->
        conn |> put_status(:unauthorized) |> json(%{error: "invalid_code"})

      {:error, :too_many_attempts} ->
        conn |> put_status(:too_many_requests) |> json(%{error: "too_many_attempts"})

      other ->
        Logger.error("verify_otp got unexpected return: #{inspect(other)}")
        conn |> put_status(:unauthorized) |> json(%{error: "invalid_code"})
    end
  end

  def verify_otp(conn, _),
    do: conn |> put_status(:bad_request) |> json(%{error: "phone_and_code_required"})

  @doc """
  GET /api/auth/me — return the authenticated owner. Used to validate
  a stored JWT on app start.
  """
  def me(conn, _params) do
    owner = conn.assigns.current_owner

    json(conn, %{
      owner: %{
        id: owner.id,
        phone_e164: owner.phone_e164,
        display_name: owner.display_name
      }
    })
  end

  # Run the layered OTP limits in order, short-circuiting on the first breach.
  # OTP sends cost money, so the limits are conservative and layered: per-IP
  # burst + hourly, a global hourly ceiling, and a per-phone daily cap. They're
  # read from config at request time (see config.exs) so ops can tune them.
  # Earlier (passing) buckets are counted; once one denies we stop, so we don't
  # inflate the remaining counters for a request we're rejecting anyway.
  defp check_otp_limits(conn, phone) do
    limits = Application.fetch_env!(:myoning_api, :rate_limits)
    ip = ClientIP.get(conn)
    phone_key = Auth.normalize_phone(phone)

    with :ok <- limit({:otp_ip_min, ip}, limits[:otp_ip_per_minute]),
         :ok <- limit({:otp_ip_hour, ip}, limits[:otp_ip_per_hour]),
         :ok <- limit(:otp_global, limits[:otp_global_per_hour]),
         :ok <- limit({:otp_phone, phone_key}, limits[:otp_phone_per_day]) do
      :ok
    end
  end

  defp limit(bucket, {max, window}) do
    case RateLimiter.hit(bucket, max, window) do
      {:allow, _count} -> :ok
      {:deny, retry_after} -> {:deny, retry_after}
    end
  end
end
