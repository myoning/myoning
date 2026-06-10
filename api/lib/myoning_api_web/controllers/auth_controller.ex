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
  alias MyoningApiWeb.OtpLimits
  alias MyoningApiWeb.Plugs.RateLimit

  def request_otp(conn, %{"phone" => phone}) when is_binary(phone) do
    case OtpLimits.check(conn, phone) do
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

end
