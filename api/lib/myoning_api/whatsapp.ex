defmodule MyoningApi.Whatsapp do
  @behaviour MyoningApi.WhatsappBehaviour

  @moduledoc """
  Minimal WhatsApp Cloud API client. Sends OTP codes during the
  test-number phase using a free-form text message inside the 24h
  customer-service window.

  Limitations of the test-number setup (documented for the migration to
  a production number):
    - Recipients must be in the allow-list configured in Meta dashboard.
    - Free-form text only works inside the 24h window opened by a
      template message. The first time we ever message a recipient, we
      send `hello_world` to open that window, then the OTP body.
    - On production, replace the free-form text with an approved
      AUTHENTICATION template (e.g., `myoning_otp` with one variable).
  """

  require Logger

  @endpoint "https://graph.facebook.com/v22.0"

  @doc """
  Send a one-time code to the given E.164 phone via WhatsApp.

  Delivery strategy, in order:

    1. If `WHATSAPP_OTP_TEMPLATE` env var is set, send that approved
       AUTHENTICATION template with `code` as the body parameter.
       Works even cold (no 24h customer-service window required) and
       is the production-grade path.
    2. Otherwise, send free-form text. Works inside an active 24h
       window; outside it, opens the window with `hello_world` and
       retries. Test-number fallback only.

  Returns `:ok` if Meta accepted, `{:error, reason}` otherwise.
  """
  @impl true
  def send_otp(phone_e164, code) when is_binary(phone_e164) and is_binary(code) do
    case otp_template_name() do
      name when is_binary(name) and byte_size(name) > 0 ->
        post_otp_template(phone_e164, code, name)

      _ ->
        post_otp_text(phone_e164, code)
    end
  end

  defp post_otp_text(phone, code) do
    body =
      "Tu código myoning es: *#{code}*\n\nVence en 5 minutos. No lo compartas con nadie."

    case post_text(phone, body) do
      :ok ->
        :ok

      {:error, :outside_window} ->
        with :ok <- post_template(phone, "hello_world", "en_US"),
             :ok <- post_text(phone, body) do
          :ok
        end

      {:error, _} = err ->
        err
    end
  end

  defp post_otp_template(phone, code, name) do
    payload = %{
      "messaging_product" => "whatsapp",
      "to" => phone,
      "type" => "template",
      "template" => %{
        "name" => name,
        "language" => %{"code" => otp_template_language()},
        "components" => [
          %{
            "type" => "body",
            "parameters" => [%{"type" => "text", "text" => code}]
          },
          %{
            "type" => "button",
            "sub_type" => "url",
            "index" => "0",
            "parameters" => [%{"type" => "text", "text" => code}]
          }
        ]
      }
    }

    request(payload)
  end

  defp otp_template_name,
    do: Application.get_env(:myoning_api, :whatsapp)[:otp_template]

  defp otp_template_language,
    do: Application.get_env(:myoning_api, :whatsapp)[:otp_template_language] || "es"

  defp post_text(phone, text) do
    payload = %{
      "messaging_product" => "whatsapp",
      "to" => phone,
      "type" => "text",
      "text" => %{"body" => text}
    }

    request(payload)
  end

  defp post_template(phone, name, lang) do
    payload = %{
      "messaging_product" => "whatsapp",
      "to" => phone,
      "type" => "template",
      "template" => %{"name" => name, "language" => %{"code" => lang}}
    }

    request(payload)
  end

  defp request(payload) do
    cfg = config()
    url = "#{@endpoint}/#{cfg.phone_number_id}/messages"

    headers = [
      {"authorization", "Bearer #{cfg.token}"},
      {"content-type", "application/json"}
    ]

    case Req.post(url, headers: headers, json: payload, retry: false) do
      {:ok, %{status: status}} when status in 200..299 ->
        Logger.info("whatsapp send ok status=#{status}")
        :ok

      {:ok, %{status: _status, body: %{"error" => %{"code" => 131_047}}}} ->
        Logger.warning("whatsapp outside 24h window")
        {:error, :outside_window}

      {:ok, %{status: status, body: body}} ->
        Logger.error("whatsapp send failed status=#{status} body=#{inspect(body)}")
        {:error, {:meta_error, status, body}}

      {:error, reason} ->
        Logger.error("whatsapp send transport error: #{inspect(reason)}")
        {:error, {:transport, reason}}
    end
  end

  defp config do
    %{
      token: Application.fetch_env!(:myoning_api, :whatsapp)[:access_token],
      phone_number_id: Application.fetch_env!(:myoning_api, :whatsapp)[:phone_number_id]
    }
  end
end
