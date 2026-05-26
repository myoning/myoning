defmodule MyoningApi.Cart do
  @moduledoc """
  Ephemeral per-browser shopping cart, backed by a public ETS table.

  Keyed by `{session_token, store_slug}` so a buyer's cart is scoped to a single
  store (an order goes to one store via WhatsApp). Items persist across LiveView
  navigations within a browser session, but not a server restart — which is fine
  for short-lived buyer carts. Mirrors the ETS-owning pattern of `RateLimiter`.

  An `item` is a map: `%{key, product_id, name, price, qty, variant_id,
  variant_name, price_delta, slot_label}`. `key` makes the same
  product+variant+slot combine instead of duplicating.
  """
  use GenServer

  @table :myoning_carts

  def start_link(_opts), do: GenServer.start_link(__MODULE__, :ok, name: __MODULE__)

  @impl true
  def init(:ok) do
    :ets.new(@table, [:set, :public, :named_table, read_concurrency: true])
    {:ok, %{}}
  end

  defp ck(token, slug), do: {token, slug}

  @doc "Items currently in the cart for this browser + store."
  def items(nil, _slug), do: []

  def items(token, slug) do
    case :ets.lookup(@table, ck(token, slug)) do
      [{_, items}] -> items
      [] -> []
    end
  end

  @doc "Add an item, merging quantity when the same product+variant+slot is already present."
  def add(nil, _slug, _item), do: []

  def add(token, slug, item) do
    existing = items(token, slug)

    items =
      case Enum.find_index(existing, &(&1.key == item.key)) do
        nil -> existing ++ [item]
        i -> List.update_at(existing, i, &%{&1 | qty: &1.qty + item.qty})
      end

    :ets.insert(@table, {ck(token, slug), items})
    items
  end

  @doc "Set the quantity of a line (min 1)."
  def set_qty(token, slug, key, qty) when is_integer(qty) and qty >= 1 do
    items =
      token
      |> items(slug)
      |> Enum.map(fn it -> if it.key == key, do: %{it | qty: qty}, else: it end)

    :ets.insert(@table, {ck(token, slug), items})
    items
  end

  @doc "Remove a line from the cart."
  def remove(token, slug, key) do
    items = token |> items(slug) |> Enum.reject(&(&1.key == key))
    :ets.insert(@table, {ck(token, slug), items})
    items
  end

  @doc "Clear the whole cart for this browser + store."
  def clear(token, slug), do: :ets.delete(@table, ck(token, slug))

  @doc "Total item count (sum of quantities)."
  def count(items), do: Enum.reduce(items, 0, &(&1.qty + &2))

  @doc "Unit price for a line, including the variant delta."
  def unit_price(item), do: item.price + (item.price_delta || 0)

  @doc "Cart subtotal in CLP."
  def subtotal(items), do: Enum.reduce(items, 0, &(unit_price(&1) * &1.qty + &2))
end
