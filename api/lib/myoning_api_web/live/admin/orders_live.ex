defmodule MyoningApiWeb.Admin.OrdersLive do
  @moduledoc """
  The store's orders. Recorded when a buyer taps "Pedir por WhatsApp" (see
  `MyoningApi.Orders`). The owner advances each order's status.
  """
  use MyoningApiWeb, :live_view

  import MyoningApiWeb.AdminComponents

  alias MyoningApi.Orders
  alias MyoningApi.Storefront.Order
  alias MyoningApiWeb.OwnerAuth

  @impl true
  def mount(%{"store_slug" => slug}, _session, socket) do
    case OwnerAuth.owned_store(socket.assigns.current_owner, slug) do
      {:ok, store} ->
        if connected?(socket), do: Phoenix.PubSub.subscribe(MyoningApi.PubSub, Orders.store_topic(store.id))

        {:ok,
         socket
         |> assign(
           store: store,
           active_tab: :orders,
           page_title: gettext("Pedidos") <> " · " <> store.name,
           statuses: Order.statuses(),
           filter: nil
         )
         |> load_orders()}

      :error ->
        {:ok, socket |> put_flash(:error, gettext("Esa tienda no es tuya.")) |> push_navigate(to: ~p"/admin")}
    end
  end

  defp load_orders(socket),
    do: assign(socket, :orders, Orders.list_for_store(socket.assigns.store, status: socket.assigns.filter))

  @impl true
  def handle_event("status", %{"id" => id, "status" => status}, socket) do
    case Orders.update_status(socket.assigns.store, id, status) do
      {:ok, _order} -> {:noreply, socket |> put_flash(:info, gettext("Pedido actualizado.")) |> load_orders()}
      _ -> {:noreply, put_flash(socket, :error, gettext("No se pudo actualizar el pedido."))}
    end
  end

  def handle_event("filter", %{"status" => status}, socket) do
    filter = if status == "", do: nil, else: status
    {:noreply, socket |> assign(filter: filter) |> load_orders()}
  end

  @impl true
  def handle_info({:order_changed, _id}, socket), do: {:noreply, load_orders(socket)}

  @impl true
  def render(assigns) do
    ~H"""
    <.admin_shell store={@store} active={:orders} title={gettext("Pedidos")} subtitle={@store.name}>
      <%!-- Status filter chips --%>
      <div class="mb-4 flex flex-wrap gap-2">
        <button
          type="button"
          phx-click="filter"
          phx-value-status=""
          class={[
            "rounded-full border px-3 py-1 text-xs font-semibold transition",
            is_nil(@filter) && "border-caramel-dark bg-caramel-soft text-caramel-dark" || "border-mo-border bg-white text-ink-soft hover:border-caramel hover:text-caramel-dark"
          ]}
        >
          {gettext("Todos")}
        </button>
        <button
          :for={s <- @statuses}
          type="button"
          phx-click="filter"
          phx-value-status={s}
          class={[
            "rounded-full border px-3 py-1 text-xs font-semibold transition",
            @filter == s && "border-caramel-dark bg-caramel-soft text-caramel-dark" || "border-mo-border bg-white text-ink-soft hover:border-caramel hover:text-caramel-dark"
          ]}
        >
          {order_status_label(s)}
        </button>
      </div>

      <.empty_state
        :if={@orders == []}
        title={gettext("Aún no hay pedidos")}
        body={gettext("Cuando un cliente pida por WhatsApp desde tu tienda, el pedido aparecerá aquí.")}
      />

      <div :if={@orders != []} class="space-y-3">
        <div :for={o <- @orders} class="rounded-2xl border border-mo-border bg-white p-4">
          <div class="flex items-center justify-between gap-2">
            <div class="flex items-center gap-2">
              <span class={["rounded-full px-2.5 py-0.5 text-xs font-bold", order_status_classes(o.status)]}>
                {order_status_label(o.status)}
              </span>
              <span :if={o.customer_name} class="text-xs font-medium text-ink-soft">👤 {o.customer_name}</span>
            </div>
            <span class="text-xs text-ink-muted">{fmt_date(o.placed_at)}</span>
          </div>

          <ul class="mt-2 space-y-0.5">
            <li :for={it <- o.items} class="flex justify-between gap-2 text-sm">
              <span class="text-ink-soft">
                {it.qty}× {it.name}<span :if={it.variant_name} class="text-ink-muted"> · {it.variant_name}</span><span
                  :if={it.slot_label}
                  class="text-ink-muted"
                > · 🕐 {it.slot_label}</span>
              </span>
              <span class="shrink-0 text-ink">{clp(it.line_total)}</span>
            </li>
          </ul>

          <p :if={o.note && o.note != ""} class="mt-2 rounded-lg bg-cream-soft px-3 py-2 text-xs text-ink-soft">
            📝 {o.note}
          </p>

          <div class="mt-2 flex items-center justify-between border-t border-mo-border pt-2">
            <span class="text-sm text-ink-soft">{gettext("Total")}</span>
            <span class="font-display font-bold text-ink">{clp(o.subtotal)}</span>
          </div>

          <div class="mt-3 flex flex-wrap gap-1.5">
            <button
              :for={s <- @statuses}
              :if={s != o.status}
              type="button"
              phx-click="status"
              phx-value-id={o.id}
              phx-value-status={s}
              data-confirm={Order.weird_transition?(o.status, s) && gettext("Cambio inusual: ¿marcar el pedido como %{status}?", status: order_status_label(s)) || nil}
              class="rounded-full border border-mo-border px-2.5 py-1 text-xs font-medium text-ink-soft transition hover:border-caramel hover:text-caramel-dark"
            >
              {order_status_label(s)}
            </button>
          </div>
        </div>
      </div>
    </.admin_shell>
    """
  end

  defp fmt_date(nil), do: ""
  defp fmt_date(dt), do: Calendar.strftime(dt, "%d-%m %H:%M")
end
