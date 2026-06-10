defmodule MyoningApiWeb.OtpLimits do
  @moduledoc """
  Layered rate-limit gate for OTP sends, shared by EVERY endpoint that can
  trigger a WhatsApp send: the JSON `POST /api/auth/request-otp` and the HTML
  login form `POST /admin/login`. OTP sends cost money, so the caps are
  conservative and layered — per-IP burst + hourly, a global hourly ceiling,
  and a per-phone daily cap — read from config at request time so ops can
  tune them (see config.exs `:rate_limits`).

  The buckets are shared across entry points on purpose: an attacker must not
  be able to dodge the spend ceiling by switching from the API to the form.
  Earlier (passing) buckets are counted; once one denies we stop, so we don't
  inflate the remaining counters for a request we're rejecting anyway.
  """

  alias MyoningApi.{Auth, RateLimiter}
  alias MyoningApiWeb.ClientIP

  @spec check(Plug.Conn.t(), String.t()) :: :ok | {:deny, pos_integer()}
  def check(conn, phone) do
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
