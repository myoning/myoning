defmodule MyoningApiWeb.Format do
  @moduledoc """
  Small view helpers shared across storefront templates: CLP money formatting,
  WhatsApp deep links, and CSS backgrounds for product/store art.

  Localizable labels here (status badges, order statuses, countdown) go through
  Gettext; the locale is whatever the request/LiveView set (see
  `MyoningApiWeb.Locale`). Money/format logic stays language-neutral.
  """
  use Gettext, backend: MyoningApiWeb.Gettext

  @doc ~S'Formats an integer CLP amount with `.` thousands separators: `18000 -> "$18.000"`.'
  def clp(nil), do: "$0"

  def clp(amount) when is_integer(amount) do
    sign = if amount < 0, do: "-", else: ""

    digits =
      amount
      |> abs()
      |> Integer.to_string()
      |> String.graphemes()
      |> Enum.reverse()
      |> Enum.chunk_every(3)
      |> Enum.map_join(".", &Enum.join/1)
      |> String.reverse()

    "#{sign}$#{digits}"
  end

  def clp(%Decimal{} = d), do: clp(d |> Decimal.round() |> Decimal.to_integer())

  @doc """
  The WhatsApp recipient for a store order. Honors the staging-only override
  (`:wa_override_phone`) so test orders route to the team's phone; falls back
  to the store's own number in production.
  """
  def wa_phone(store_phone) do
    case Application.get_env(:myoning_api, :wa_override_phone) do
      p when is_binary(p) and p != "" -> p
      _ -> store_phone
    end
  end

  @doc "Builds a `wa.me` link with a URL-encoded, prefilled message. Nil if no phone."
  def wa_link(phone, message) when is_binary(phone) do
    case String.replace(phone, ~r/\D/, "") do
      "" -> nil
      digits -> "https://wa.me/#{digits}?text=#{URI.encode(message)}"
    end
  end

  def wa_link(_, _), do: nil

  @doc "Inline CSS background for a product: image if present, else gradient, else a soft caramel."
  def product_bg(%{image_url: url}) when is_binary(url) and url != "" do
    "background-image: url('#{url}'); background-size: cover; background-position: center;"
  end

  def product_bg(%{gradient: gradient}), do: gradient_css(gradient)
  def product_bg(_), do: gradient_css([])

  @doc "CSS background from a gradient color list (`[from, to]`), or a fallback."
  def gradient_css([from, to | _]),
    do: "background-image: linear-gradient(135deg, #{from}, #{to});"

  def gradient_css([single]), do: "background-color: #{single};"
  def gradient_css(_), do: "background-image: linear-gradient(135deg, #F5E1C8, #E7C9A0);"

  @doc "True when a product has a real (owner-uploaded) photo to show."
  def has_image?(%{image_url: u}) when is_binary(u) and u != "", do: true
  def has_image?(_), do: false

  @doc "A relevant food emoji for a product, inferred from its name."
  def product_emoji(name) do
    n = String.downcase(name || "")

    cond do
      n =~ "empanada" -> "🥟"
      n =~ "torta" or n =~ "cake" or n =~ "cheesecake" or n =~ "pie" or
          n =~ "queque" or n =~ "leches" or n =~ "postre" or n =~ "kuchen" -> "🍰"
      n =~ "galleta" or n =~ "cookie" or n =~ "brownie" or n =~ "alfajor" -> "🍪"
      n =~ "pan" or n =~ "masa" or n =~ "baguette" or n =~ "marraqueta" or n =~ "hallulla" -> "🥖"
      n =~ "café" or n =~ "cafe" or n =~ "latte" or n =~ "capuchino" or
          n =~ "espresso" or n =~ "mocha" or n =~ "cortado" -> "☕"
      n =~ "jugo" or n =~ "bebida" or n =~ "limonada" or n =~ "batido" -> "🧃"
      n =~ "sushi" or n =~ "roll" or n =~ "nigiri" or n =~ "sashimi" or n =~ "handroll" -> "🍣"
      n =~ "planta" or n =~ "suculenta" or n =~ "cactus" or n =~ "maceta" -> "🪴"
      n =~ "mermelada" or n =~ "conserva" or n =~ "salsa" or n =~ "miel" -> "🍯"
      n =~ "vela" or n =~ "candle" or n =~ "aroma" -> "🕯️"
      n =~ "kimchi" or n =~ "korean" or n =~ "corean" or n =~ "bibimbap" -> "🍲"
      true -> "🍽️"
    end
  end

  @doc "Up to two uppercase initials from significant words of a store name."
  def initials(name) when is_binary(name) do
    name
    |> String.split(~r/\s+/, trim: true)
    |> Enum.reject(&(String.downcase(&1) in ~w(de la el y los las del en)))
    |> Enum.take(2)
    |> Enum.map_join("", &String.first/1)
    |> String.upcase()
  end

  def initials(_), do: "·"

  @doc """
  Plan-tier emblem shown right before a store's name: a silver star (silver),
  a gold star (gold), or a diamond 💎 (diamond). Returns safe HTML — the markup
  is static (no user input), so raw is safe here.
  """
  def tier_mark("gold"),
    do: Phoenix.HTML.raw(~s(<span style="color:#D4AF37" title="Gold">★</span>))

  def tier_mark("diamond"),
    do: Phoenix.HTML.raw(~s(<span title="Diamond">💎</span>))

  def tier_mark(_silver),
    do: Phoenix.HTML.raw(~s(<span style="color:#9CA3AF" title="Silver">★</span>))

  @doc ~S'Rating as a one-decimal string: `4.9`.'
  def rating_str(%Decimal{} = d), do: d |> Decimal.round(1) |> Decimal.to_string()
  def rating_str(n) when is_float(n), do: :erlang.float_to_binary(n, decimals: 1)
  def rating_str(n) when is_integer(n), do: :erlang.float_to_binary(n / 1, decimals: 1)
  def rating_str(_), do: "0.0"

  @doc "Returns `{label, css_classes}` for a product status badge, or nil if none."
  def status_badge("lowstock"), do: {gettext("Quedan pocas"), "bg-warn-bg text-warn-ink"}
  def status_badge("soldout"), do: {gettext("Agotado"), "bg-danger-bg text-danger-ink"}
  def status_badge("oncommission"), do: {gettext("Por encargo"), "bg-caramel-soft text-caramel-dark"}
  def status_badge(_), do: nil

  @doc "True when a product can't be ordered right now."
  def soldout?(%{status: "soldout"}), do: true
  def soldout?(_), do: false

  @doc "Localized label for an order status (status keys themselves stay English)."
  def order_status_label("pending"), do: gettext("Pendiente")
  def order_status_label("confirmed"), do: gettext("Confirmado")
  def order_status_label("awaiting_payment"), do: gettext("En espera de pago")
  def order_status_label("ready"), do: gettext("Listo para retirar")
  def order_status_label("delivered"), do: gettext("Entregado")
  def order_status_label("cancelled"), do: gettext("Cancelado")
  def order_status_label(_), do: gettext("Pendiente")

  @doc "Tailwind classes for an order-status badge."
  def order_status_classes("ready"), do: "bg-success-bg text-success-ink"
  def order_status_classes("delivered"), do: "bg-success-bg text-success-ink"
  def order_status_classes("confirmed"), do: "bg-caramel-soft text-caramel-dark"
  def order_status_classes("cancelled"), do: "bg-danger-bg text-danger-ink"
  def order_status_classes(_), do: "bg-warn-bg text-warn-ink"

  @doc ~S'Human "N días y N horas" countdown until a datetime (slug-mudanza page).'
  def countdown_text(nil), do: ""

  def countdown_text(%DateTime{} = until) do
    secs = max(DateTime.diff(until, DateTime.utc_now(), :second), 0)
    d = div(secs, 86_400)
    h = div(rem(secs, 86_400), 3600)

    cond do
      d > 0 -> gettext("%{days} y %{hours}", days: days_text(d), hours: hours_text(h))
      h > 0 -> hours_text(h)
      true -> gettext("menos de una hora")
    end
  end

  defp days_text(d), do: ngettext("%{count} día", "%{count} días", d)
  defp hours_text(h), do: ngettext("%{count} hora", "%{count} horas", h)
end
