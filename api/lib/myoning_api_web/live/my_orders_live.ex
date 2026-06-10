defmodule MyoningApiWeb.MyOrdersLive do
  @moduledoc """
  Buyer order history at `/orders`, across every store. Buyers have no
  account — orders are tied to the device's signed cart token, so this shows
  "the orders you made from this device" with no login.
  """
  use MyoningApiWeb, :live_view

  alias MyoningApi.Orders

  @impl true
  def mount(_params, session, socket) do
    token = session["cart_token"]

    if connected?(socket) and is_binary(token) do
      Phoenix.PubSub.subscribe(MyoningApi.PubSub, Orders.buyer_topic(token))
    end

    {:ok,
     assign(socket,
       page_title: gettext("Mis pedidos"),
       cart_token: token,
       orders: Orders.list_for_buyer_all(token)
     )}
  end

  @impl true
  def handle_info({:order_changed, _id}, socket) do
    {:noreply, assign(socket, orders: Orders.list_for_buyer_all(socket.assigns.cart_token))}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="mx-auto w-full max-w-2xl px-4 pb-16 pt-6">
      <.link
        navigate={~p"/stores"}
        class="mb-4 inline-flex items-center gap-1 text-sm text-ink-soft transition hover:text-ink"
      >
        ← {gettext("Vitrina")}
      </.link>

      <h1 class="font-display text-2xl font-bold text-ink">{gettext("Mis pedidos")}</h1>
      <p class="mt-1 text-sm text-ink-muted">{gettext("Tus pedidos desde este dispositivo — no necesitas cuenta.")}</p>

      <div :if={@orders == []} class="mt-6 rounded-2xl border border-mo-border bg-white p-8 text-center text-ink-soft">
        {gettext("Aún no has hecho pedidos.")}
        <.link navigate={~p"/stores"} class="mt-2 block font-semibold text-caramel-dark">
          {gettext("Explorar tiendas")}
        </.link>
      </div>

      <div :if={@orders != []} class="mt-4 space-y-3">
        <div :for={o <- @orders} class="rounded-2xl border border-mo-border bg-white p-4">
          <div class="flex items-center justify-between gap-2">
            <.link
              navigate={~p"/#{o.store.slug}"}
              class="truncate font-display font-bold text-ink transition hover:text-caramel-dark"
            >
              {tier_mark(o.store.tier)} {o.store.name}
            </.link>
            <span class="shrink-0 text-xs text-ink-muted">{fmt_date(o.placed_at)}</span>
          </div>

          <div class="mt-1">
            <span class={["rounded-full px-2.5 py-0.5 text-xs font-bold", order_status_classes(o.status)]}>
              {order_status_label(o.status)}
            </span>
          </div>

          <ul class="mt-2 space-y-0.5">
            <li :for={it <- o.items} class="text-sm text-ink-soft">
              {it.qty}× {it.name}<span :if={it.variant_name} class="text-ink-muted"> · {it.variant_name}</span><span
                :if={it.slot_label}
                class="text-ink-muted"
              > · 🕐 {it.slot_label}</span>
            </li>
          </ul>

          <div class="mt-2 flex items-center justify-between border-t border-mo-border pt-2">
            <span class="text-sm text-ink-soft">{gettext("Total")}</span>
            <span class="font-display font-bold text-ink">{clp(o.subtotal)}</span>
          </div>
        </div>
      </div>
    </div>
    """
  end

  defp fmt_date(nil), do: ""
  defp fmt_date(dt), do: Calendar.strftime(dt, "%d-%m-%Y %H:%M")
end
