defmodule MyoningApi.Auth.Token do
  @moduledoc """
  Minimal HS256 JWT for owner sessions. Handcoded over `:crypto` and
  `Base.url_encode64/2` to avoid pulling in the Joken/JOSE chain that
  conflicts with the Erlang/OTP version on the VPS.

  Lifetime is 90 days — there's no client-side logout beyond clearing
  storage and forcing Vero to re-OTP frequently is friction we don't
  need yet.
  """

  @ttl_seconds 60 * 60 * 24 * 90

  def sign(owner_id) when is_binary(owner_id) do
    now = DateTime.utc_now() |> DateTime.to_unix()

    payload = %{
      "sub" => owner_id,
      "iss" => "myoning-api",
      "aud" => "myoning-app",
      "iat" => now,
      "exp" => now + @ttl_seconds
    }

    header = %{"alg" => "HS256", "typ" => "JWT"}

    h = b64url(Jason.encode!(header))
    p = b64url(Jason.encode!(payload))
    sig = b64url(:crypto.mac(:hmac, :sha256, secret(), "#{h}.#{p}"))

    "#{h}.#{p}.#{sig}"
  end

  def verify_jwt(token) when is_binary(token) do
    with [h, p, s] <- String.split(token, ".", parts: 3),
         expected = b64url(:crypto.mac(:hmac, :sha256, secret(), "#{h}.#{p}")),
         true <- Plug.Crypto.secure_compare(expected, s),
         {:ok, payload_json} <- Base.url_decode64(p, padding: false),
         {:ok, %{"sub" => sub, "exp" => exp}} <- Jason.decode(payload_json),
         true <- exp > DateTime.utc_now() |> DateTime.to_unix() do
      {:ok, sub}
    else
      _ -> {:error, :invalid_token}
    end
  end

  def verify_jwt(_), do: {:error, :invalid_token}

  defp b64url(bin), do: Base.url_encode64(bin, padding: false)

  defp secret, do: Application.fetch_env!(:myoning_api, :jwt_secret)
end
