defmodule MyoningApi.Orders do
  @moduledoc """
  Records and reads orders. myoning never processes payment — an "order" is the
  snapshot we keep when a buyer taps "Pedir por WhatsApp", so the owner has a
  running list and the buyer can see what they asked for and its status.
  """
  import Ecto.Query, warn: false

  alias MyoningApi.{Cart, Plans, Repo}
  alias MyoningApi.Storefront.{Order, Store}

  @doc """
  Persist an order from the buyer's current cart `items` (the `Cart` item maps).
  Returns `{:ok, order}`, `{:error, changeset}`, `{:error, :empty}`, or
  `{:error, :exhausted}` when the store's monthly contact cap is spent (the UI
  gates too; this is the backstop for direct-URL attempts). Each recorded
  order counts one lead against the store's monthly cap.
  """
  def create_from_cart(store, cart_token, items, opts \\ [])

  def create_from_cart(_store, _cart_token, [], _opts), do: {:error, :empty}

  def create_from_cart(%Store{} = store, cart_token, items, opts) do
    subtotal = Cart.subtotal(items)
    items_hash = items_fingerprint(items)
    # Fresh row for the cap check — the caller's struct may be minutes old.
    fresh = Repo.get!(Store, store.id)

    cond do
      fresh.is_paused ->
        {:error, :paused}

      Plans.exhausted?(fresh) ->
        {:error, :exhausted}

      existing = recent_duplicate(store, cart_token, subtotal, items_hash) ->
        # Almost certainly a double-tap — reuse the just-placed order.
        {:ok, existing}

      true ->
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

        raw_name = opts[:customer_name]
        customer_name = if is_binary(raw_name) and String.trim(raw_name) != "", do: String.trim(raw_name), else: nil

        result =
          %Order{}
          |> Order.changeset(%{
            store_id: store.id,
            cart_token: cart_token,
            status: "pending",
            subtotal: subtotal,
            items_hash: items_hash,
            note: opts[:note],
            customer_name: customer_name,
            placed_at: DateTime.utc_now() |> DateTime.truncate(:second),
            items: order_items
          })
          |> Repo.insert()

        with {:ok, order} <- result do
          count_lead(store)
          notify_owner(store, order)
          broadcast_order(order)
        end

        result
    end
  end

  # One new order -> one WhatsApp heads-up to the store owner (the admin is
  # not an always-open tab). Async + fail-soft: a Meta hiccup must never take
  # an order down. DORMANT unless WHATSAPP_ORDER_TEMPLATE is configured.
  defp notify_owner(%Store{} = store, %Order{} = order) do
    template = Application.get_env(:myoning_api, :whatsapp)[:order_template]

    if is_binary(template) and template != "" do
      phone = notification_phone(store)
      units = order.items |> Enum.map(& &1.qty) |> Enum.sum()

      data = %{
        store_name: store.name,
        items_label: "#{units} #{if units == 1, do: "ítem", else: "ítems"}",
        total_label: "$#{thousands(order.subtotal)}"
      }

      dispatch(fn -> whatsapp_impl().send_order_notification(phone, data) end)
    end

    :ok
  end

  # Staging routes ALL order-related WhatsApp to the team phone (same override
  # the buyer's wa.me link honors); prod uses the store's own number.
  defp notification_phone(%Store{whatsapp_phone: own}) do
    case Application.get_env(:myoning_api, :wa_override_phone) do
      p when is_binary(p) and p != "" -> p
      _ -> own
    end
  end

  defp whatsapp_impl,
    do: Application.get_env(:myoning_api, :whatsapp_impl, MyoningApi.Whatsapp)

  # Inline in tests (deterministic); supervised fire-and-forget elsewhere.
  defp dispatch(fun) do
    if Application.get_env(:myoning_api, :notify_inline, false) do
      fun.()
    else
      Task.Supervisor.start_child(MyoningApi.TaskSupervisor, fun)
    end
  end

  defp thousands(n) when is_integer(n) do
    n
    |> Integer.to_string()
    |> String.graphemes()
    |> Enum.reverse()
    |> Enum.chunk_every(3)
    |> Enum.map_join(".", &Enum.join/1)
    |> String.reverse()
  end

  # Anti double-order: the same device re-sending the SAME cart (matched by
  # items fingerprint, not just total) at the same store within a short window
  # is a double-tap. A different cart that happens to cost the same is a real
  # second order and goes through.
  @dedup_window_seconds 30
  defp recent_duplicate(%Store{id: store_id}, cart_token, subtotal, items_hash)
       when is_binary(cart_token) do
    cutoff =
      DateTime.utc_now() |> DateTime.add(-@dedup_window_seconds, :second) |> DateTime.truncate(:second)

    Order
    |> where(
      [o],
      o.store_id == ^store_id and o.cart_token == ^cart_token and o.subtotal == ^subtotal and
        o.items_hash == ^items_hash and o.placed_at >= ^cutoff
    )
    |> order_by(desc: :placed_at)
    |> limit(1)
    |> Repo.one()
  end

  defp recent_duplicate(_store, _cart_token, _subtotal, _items_hash), do: nil

  # Stable fingerprint of the normalized line items (order-insensitive).
  defp items_fingerprint(items) do
    items
    |> Enum.map(fn it ->
      {Map.get(it, :product_id), Map.get(it, :variant_id), Map.get(it, :slot_label), it.qty,
       Cart.unit_price(it)}
    end)
    |> Enum.sort()
    |> :erlang.term_to_binary()
    |> then(&:crypto.hash(:sha256, &1))
    |> Base.encode16(case: :lower)
  end

  # One recorded order = one lead against the store's monthly cap. Atomic, and
  # period-aware: a stale `leads_period` means a new month started, so the
  # counter restarts at 1 instead of incrementing (Plans.leads_used_now reads
  # stale periods as 0 — that pair is the whole "no monthly job" design).
  defp count_lead(%Store{id: store_id}) do
    period = Plans.current_period()

    from(s in Store,
      where: s.id == ^store_id,
      update: [
        set: [
          leads_used:
            fragment(
              "CASE WHEN leads_period = ? THEN COALESCE(leads_used, 0) + 1 ELSE 1 END",
              ^period
            ),
          leads_period: ^period
        ]
      ]
    )
    |> Repo.update_all([])
  end

  @doc "Orders for a store (owner admin), newest first. Optional second arg keyword list with `status: nil | binary`."
  def list_for_store(%Store{id: id}, opts \\ []) do
    query =
      Order
      |> where(store_id: ^id)
      |> order_by(desc: :placed_at)
      |> preload(:items)

    case opts[:status] do
      s when is_binary(s) and s != "" -> where(query, [o], o.status == ^s)
      _ -> query
    end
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
