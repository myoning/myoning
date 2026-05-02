defmodule MyoningApiWeb.AuthController do
  @moduledoc """
  POST /api/auth/request-otp — kicks off WhatsApp OTP delivery.
  POST /api/auth/verify-otp  — exchanges code for a JWT.

  Auth: none (these are the endpoints that mint auth).
  Contract: API_CONTRACTS.md#post-auth-request-otp / #post-auth-verify-otp
  Used by: Flutter `AuthService` (login flow).
  """
  use MyoningApiWeb, :controller

  alias MyoningApi.Auth

  def request_otp(conn, %{"phone" => phone}) do
    case Auth.request_otp(phone) do
      {:ok, :sent} ->
        json(conn, %{status: "sent"})

      {:error, :invalid_phone} ->
        conn |> put_status(:unprocessable_entity) |> json(%{error: "invalid_phone"})

      {:error, :rate_limited} ->
        conn |> put_status(:too_many_requests) |> json(%{error: "rate_limited"})

      {:error, {:whatsapp, reason}} ->
        conn
        |> put_status(:bad_gateway)
        |> json(%{error: "whatsapp_failed", details: inspect(reason)})
    end
  end

  def request_otp(conn, _),
    do: conn |> put_status(:bad_request) |> json(%{error: "phone_required"})

  def verify_otp(conn, %{"phone" => phone, "code" => code}) do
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
