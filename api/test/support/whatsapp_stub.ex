defmodule MyoningApi.WhatsappStub do
  @behaviour MyoningApi.WhatsappBehaviour

  @moduledoc """
  Test double for WhatsApp delivery. Each test sets a callback in its
  process dictionary under `:whatsapp_stub`; the stub looks it up and
  invokes it. The delivery never reaches the network.
  """

  @impl true
  def send_otp(phone, code) do
    case Process.get(:whatsapp_stub) do
      nil -> :ok
      fun when is_function(fun, 2) -> fun.(phone, code)
    end
  end
end
