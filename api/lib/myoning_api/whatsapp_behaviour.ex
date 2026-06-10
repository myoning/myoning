defmodule MyoningApi.WhatsappBehaviour do
  @moduledoc """
  Boundary for WhatsApp OTP delivery. The real implementation lives in
  `MyoningApi.Whatsapp`; tests swap in a stub via `:whatsapp_impl`
  Application env.
  """

  @callback send_otp(phone_e164 :: String.t(), code :: String.t()) ::
              :ok | {:error, term()}

  @callback send_order_notification(phone_e164 :: String.t(), data :: map()) ::
              :ok | {:error, term()}
end
