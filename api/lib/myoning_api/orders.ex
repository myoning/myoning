defmodule MyoningApi.Orders do
  @moduledoc """
  Records and reads orders. myoning never processes payment — an "order" is the
  snapshot we keep when a buyer taps "Pedir por WhatsApp", so the owner has a
  running list and the buyer can see what they asked for and its status.
  """
  import Ecto.Query, warn: false

  alias MyoningApi.{Cart, Repo}
  alias MyoningApi.Storefront.{Order, Store}

  @doc """
  Persist an order from the buyer's current cart `items` (the `Cart` item maps).
  Returns `{:ok, order}` or `{:error, changeset}`. Empty carts are a no-op.
  """
  def create_from_cart(store, cart_token, items, opts \\ [])

  def create_from_cart(_store, _cart_token, [], _opts), do: {:error, :empty}

  def create_from_cart(%Store{} = store, cart_token, items, opts) do
    subtotal = Cart.subtotal(items)

    case recent_duplicate(store, cart_token, subtotal) do
      %Order{} = existing ->
        # Almost certainly a double-tap — reuse the just-placed order.
        {:ok, existing}

      nil ->
        order_items =
          items
          |> Enum.with_index()
          |> Enum.map(fn {it, i} ->
            unit = Cart.unit_price(it)

            %{
              name: it.name,
              variant_name: Map.get(it, :variant_name),
              slot_label: Map.get(it, :slot_label),
              qty: it.qty,
              unit_price: unit,
              line_total: unit * it.qty,
              position: i
            }
          end)

        result =
          %Order{}
          |> Order.changeset(%{
            store_id: store.id,
            cart_token: cart_token,
            status: "pending",
            subtotal: subtotal,
            note: opts[:note],
            placed_at: DateTime.utc_now() |> DateTime.truncate(:second),
            items: order_items
          })
          |> Repo.insert()

        with {:ok, order} <- result, do: broadcast_order(order)
        result
    end
  end

  # Anti double-order: the same device ordering the same total at the same store
  # within a short window is a double-tap, not a real second order.
  @dedup_window_seconds 30
  defp recent_duplicate(%Store{id: store_id}, cart_token, subtotal) when is_binary(cart_token) do
    cutoff =
      DateTime.utc_now() |> DateTime.add(-@dedup_window_seconds, :second) |> DateTime.truncate(:second)

    Order
    |> where(
      [o],
      o.store_id == ^store_id and o.cart_token == ^cart_token and o.subtotal == ^subtotal and
        o.placed_at >= ^cutoff
    )
    |> order_by(desc: :placed_at)
    |> limit(1)
    |> Repo.one()
  end

  defp recent_duplicate(_store, _cart_token, _subtotal), do: nil

  @doc "Orders for a store (owner admin), newest first."
  def list_for_store(%Store{id: id}) do
    Order
    |> where(store_id: ^id)
    |> order_by(desc: :placed_at)
    |> preload(:items)
    |> Repo.all()
  end

  @doc "Orders a given buyer device placed at a store (buyer history)."
  def list_for_buyer(cart_token, %Store{id: id}) when is_binary(cart_token) do
    Order
    |> where(cart_token: ^cart_token, store_id: ^id)
    |> order_by(desc: :placed_at)
    |> preload(:items)
    |> Repo.all()
  end

  def list_for_buyer(_cart_token, _store), do: []

  @doc "Every order a device placed, across all stores (the global buyer history)."
  def list_for_buyer_all(cart_token) when is_binary(cart_token) and cart_token != "" do
    Order
    |> where(cart_token: ^cart_token)
    |> order_by(desc: :placed_at)
    |> preload([:items, :store])
    |> Repo.all()
  end

  def list_for_buyer_all(_cart_token), do: []

  @doc "Count of orders for a store."
  def count_for_store(%Store{id: id}) do
    Repo.aggregate(from(o in Order, where: o.store_id == ^id), :count)
  end

  @doc "Update an order's status, but only if it belongs to the given store."
  def update_status(%Store{id: store_id}, order_id, status) do
    case Repo.get(Order, order_id) do
      %Order{store_id: ^store_id} = order ->
        with {:ok, updated} <- order |> Order.status_changeset(%{status: status}) |> Repo.update() do
          broadcast_order(updated)
          {:ok, updated}
        end

      %Order{} ->
        {:error, :forbidden}

      nil ->
        {:error, :not_found}
    end
  end

  @doc "Topics a process can subscribe to for live order updates."
  def store_topic(store_id), do: "store_orders:#{store_id}"
  def buyer_topic(cart_token), do: "buyer_orders:#{cart_token}"

  # Notify the store's admin view and the buyer's device so new orders and
  # status changes reflect live, without a refresh.
  defp broadcast_order(%Order{} = order) do
    Phoenix.PubSub.broadcast(MyoningApi.PubSub, store_topic(order.store_id), {:order_changed, order.id})

    if order.cart_token do
      Phoenix.PubSub.broadcast(MyoningApi.PubSub, buyer_topic(order.cart_token), {:order_changed, order.id})
    end

    :ok
  end
end
