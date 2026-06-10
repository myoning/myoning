defmodule MyoningApi.Whatsapp do
  @behaviour MyoningApi.WhatsappBehaviour

  @moduledoc """
  WhatsApp Cloud API client for OTP delivery.

  Single delivery path: send a Meta-approved AUTHENTICATION template
  whose name is configured via `WHATSAPP_OTP_TEMPLATE`. Templates work
  cold (no 24h customer-service window required), which is the only
  way to reliably reach a user who hasn't messaged us first.

  We do NOT fall back to free-form text. Earlier code did, on the
  premise that sending a template would re-open the 24h window — that
  premise is wrong (only inbound user messages open the window). The
  fallback was a parche that masked deliverability failures.

  Required Meta dashboard work, once per WABA:
    - Create AUTHENTICATION template `myoning_otp` (or whatever name
      you set in `WHATSAPP_OTP_TEMPLATE`) with a single body variable
      for the code, and a Copy Code button. AUTH templates auto-approve
      in minutes for verified WABAs. See `docs/whatsapp_otp_template.md`.
  """

  require Logger

  @endpoint "https://graph.facebook.com/v22.0"

  @doc """
  Send a one-time code to the given E.164 phone via the configured
  AUTHENTICATION template. Returns `:ok` if Meta accepted, or a
  structured error otherwise. `:no_template` means the env var isn't
  set — the caller should treat that as a configuration error, not a
  transient failure.
  """
  @impl true
  def send_otp(phone_e164, code) when is_binary(phone_e164) and is_binary(code) do
    case otp_template_name() do
      name when is_binary(name) and byte_size(name) > 0 ->
        post_otp_template(phone_e164, code, name)

      _ ->
        Logger.error(
          "WHATSAPP_OTP_TEMPLATE is not set. Approve a Meta AUTHENTICATION " <>
            "template and configure the env var before requesting OTPs."
        )

        {:error, :no_template}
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

  @doc """
  Notify a store OWNER that a new order arrived. Uses a Meta-approved UTILITY
  template (`WHATSAPP_ORDER_TEMPLATE`) with three text params:
  {{1}} store name · {{2}} items summary ("3 ítems") · {{3}} total ("$12.500").

  DORMANT until the template is created+approved in Meta Business Manager and
  the env var is set — `{:error, :no_template}` is an expected no-op then, so
  enabling the feature is pure configuration, no deploy.
  """
  @impl true
  def send_order_notification(phone_e164, %{} = data) when is_binary(phone_e164) do
    case order_template_name() do
      name when is_binary(name) and byte_size(name) > 0 ->
        payload = %{
          "messaging_product" => "whatsapp",
          "to" => phone_e164,
          "type" => "template",
          "template" => %{
            "name" => name,
            "language" => %{"code" => order_template_language()},
            "components" => [
              %{
                "type" => "body",
                "parameters" => [
                  %{"type" => "text", "text" => to_string(data[:store_name])},
                  %{"type" => "text", "text" => to_string(data[:items_label])},
                  %{"type" => "text", "text" => to_string(data[:total_label])}
                ]
              }
            ]
          }
        }

        request(payload)

      _ ->
        Logger.info("order notification skipped: WHATSAPP_ORDER_TEMPLATE not set")
        {:error, :no_template}
    end
  end

  defp otp_template_name,
    do: Application.get_env(:myoning_api, :whatsapp)[:otp_template]

  defp otp_template_language,
    do: Application.get_env(:myoning_api, :whatsapp)[:otp_template_language] || "es"

  defp order_template_name,
    do: Application.get_env(:myoning_api, :whatsapp)[:order_template]

  defp order_template_language,
    do: Application.get_env(:myoning_api, :whatsapp)[:order_template_language] || "es"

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
