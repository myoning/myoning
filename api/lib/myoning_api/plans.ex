defmodule MyoningApi.Plans do
  @moduledoc """
  Store plan tiers and their feature limits. `silver` is the free tier (default);
  `gold` and `diamond` unlock more. The tiers themselves are a real product
  feature (they ship to prod); only the *free one-click upgrade* is staging-only
  (see `free_upgrade_enabled?/0`).

  Tier *keys* and `label/1` (Silver/Gold/Diamond) are brand names — not
  translated. The `features/1` bullets are display copy, so they go through
  Gettext.
  """
  use Gettext, backend: MyoningApiWeb.Gettext

  @tiers ~w(silver gold diamond)

  def tiers, do: @tiers
  def valid?(tier), do: tier in @tiers
  def default, do: "silver"

  def label("gold"), do: "Gold"
  def label("diamond"), do: "Diamond"
  def label(_), do: "Silver"

  @doc "Max products an owner may publish. `:infinity` = unlimited."
  def product_limit("gold"), do: 50
  def product_limit("diamond"), do: :infinity
  def product_limit(_), do: 10

  @doc "Monthly contact (lead) cap."
  def leads_cap("gold"), do: 10_000
  def leads_cap("diamond"), do: 1_000_000
  def leads_cap(_), do: 1_000

  @doc ~S'The current monthly window for lead counting, e.g. "2026-06".'
  def current_period, do: Calendar.strftime(Date.utc_today(), "%Y-%m")

  @doc """
  Contacts used in the CURRENT month. `leads_used` resets lazily: a count
  stamped with an older `leads_period` reads as 0, and the next order write
  re-stamps the new period (see `MyoningApi.Orders.count_lead/1`) — so no
  scheduled job is needed for the monthly reset.
  """
  def leads_used_now(%{leads_period: period, leads_used: used}) do
    if period == current_period(), do: used || 0, else: 0
  end

  @doc "True when the store's monthly contact cap is spent."
  def exhausted?(%{leads_cap: cap} = store) do
    leads_used_now(store) >= (cap || 1_000_000)
  end

  @doc "Whether the storefront shows the “Hecho con myoning” badge."
  def watermark?("silver"), do: true
  def watermark?(_), do: false

  @doc "Whether the plan unlocks product variants + pickup slots (owner-side editing is future)."
  def variants?("silver"), do: false
  def variants?(_), do: true

  @doc "Short feature bullets per tier (localized display copy)."
  def features("gold"),
    do: [
      gettext("Hasta 50 productos"),
      gettext("10.000 contactos al mes"),
      gettext("Sin sello"),
      gettext("Variantes y horarios de retiro")
    ]

  def features("diamond"),
    do: [
      gettext("Productos ilimitados"),
      gettext("Contactos ilimitados"),
      gettext("Sin sello"),
      gettext("Todo lo de Gold + extras")
    ]

  def features(_),
    do: [
      gettext("Hasta 10 productos"),
      gettext("1.000 contactos al mes"),
      gettext("Con sello “Hecho con myoning”")
    ]

  @doc """
  Whether the staging-only **free** one-click upgrade is enabled. Driven by
  `ALLOW_FREE_UPGRADE` (read in runtime.exs). Production never sets it, so the
  upgrade buttons never render and the handler no-ops there.
  """
  def free_upgrade_enabled?, do: Application.get_env(:myoning_api, :allow_free_upgrade, false) == true
end
