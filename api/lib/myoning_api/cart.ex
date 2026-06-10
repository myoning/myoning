defmodule MyoningApi.Cart do
  @moduledoc """
  Ephemeral per-browser shopping cart, backed by a public ETS table.

  Keyed by `{session_token, store_id}` — the store's PERMANENT id, never the
  slug: a rename mid-session must not orphan the buyer's cart, and a slug
  later recycled by a different store must never resurface someone's stale
  items. Items persist across LiveView navigations within a browser session,
  but not a server restart — fine for short-lived buyer carts.

  Entries carry a last-touched timestamp and a periodic sweeper drops carts
  untouched for #{div(60 * 60 * 48, 3600)}h, so the table can't grow unbounded.

  An `item` is a map: `%{key, product_id, name, price, qty, variant_id,
  variant_name, price_delta, slot_label}`. `key` makes the same
  product+variant+slot combine instead of duplicating.
  """
  use GenServer

  @table :myoning_carts
  @max_idle_seconds 60 * 60 * 48
  @sweep_interval_ms :timer.hours(1)

  def start_link(_opts), do: GenServer.start_link(__MODULE__, :ok, name: __MODULE__)

  @impl true
  def init(:ok) do
    :ets.new(@table, [:set, :public, :named_table, read_concurrency: true])
    schedule_sweep()
    {:ok, %{}}
  end

  defp ck(token, store_id), do: {token, store_id}
  defp now, do: System.system_time(:second)

  @doc "Items currently in the cart for this browser + store."
  def items(nil, _store_id), do: []

  def items(token, store_id) do
    case :ets.lookup(@table, ck(token, store_id)) do
      [{_, items, _touched_at}] -> items
      [] -> []
    end
  end

  @doc "Add an item, merging quantity when the same product+variant+slot is already present."
  def add(nil, _store_id, _item), do: []

  def add(token, store_id, item) do
    existing = items(token, store_id)

    items =
      case Enum.find_index(existing, &(&1.key == item.key)) do
        nil -> existing ++ [item]
        i -> List.update_at(existing, i, &%{&1 | qty: &1.qty + item.qty})
      end

    put(token, store_id, items)
  end

  @doc "Set the quantity of a line (min 1)."
  def set_qty(token, store_id, key, qty) when is_integer(qty) and qty >= 1 do
    items =
      token
      |> items(store_id)
      |> Enum.map(fn it -> if it.key == key, do: %{it | qty: qty}, else: it end)

    put(token, store_id, items)
  end

  @doc "Remove a line from the cart."
  def remove(token, store_id, key) do
    items = token |> items(store_id) |> Enum.reject(&(&1.key == key))
    put(token, store_id, items)
  end

  @doc "Clear the whole cart for this browser + store."
  def clear(token, store_id), do: :ets.delete(@table, ck(token, store_id))

  defp put(token, store_id, items) do
    :ets.insert(@table, {ck(token, store_id), items, now()})
    items
  end

  @doc false
  # Drop carts idle longer than `max_idle_seconds`. Public for tests; the
  # GenServer calls it hourly.
  def prune_older_than(max_idle_seconds \\ @max_idle_seconds) do
    cutoff = now() - max_idle_seconds
    :ets.select_delete(@table, [{{:_, :_, :"$1"}, [{:<, :"$1", cutoff}], [true]}])
  end

  @doc "Total item count (sum of quantities)."
  def count(items), do: Enum.reduce(items, 0, &(&1.qty + &2))

  @doc "Unit price for a line, including the variant delta."
  def unit_price(item), do: item.price + (item.price_delta || 0)

  @doc "Cart subtotal in CLP."
  def subtotal(items), do: Enum.reduce(items, 0, &(unit_price(&1) * &1.qty + &2))

  # ---- GenServer -------------------------------------------------------

  @impl true
  def handle_info(:sweep, state) do
    prune_older_than()
    schedule_sweep()
    {:noreply, state}
  end

  defp schedule_sweep, do: Process.send_after(self(), :sweep, @sweep_interval_ms)
end
