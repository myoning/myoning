defmodule MyoningApiWeb.CartLive do
  @moduledoc "Cart at /:slug/cart — review items, then order via WhatsApp."
  use MyoningApiWeb, :live_view

  alias MyoningApi.{Cart, Orders, Plans, Storefront}

  @impl true
  def mount(%{"slug" => slug}, session, socket) do
    case Storefront.get_store_by_slug(slug) do
      nil ->
        # Real 404, consistent with the storefront page.
        raise MyoningApiWeb.NotFoundError

      store ->
        {:ok,
         socket
         |> assign(
           page_title: gettext("Carrito") <> " · " <> store.name,
           store: store,
           cart_token: session["cart_token"],
           # Cap spent or store paused -> no ordering from here either.
           exhausted: Plans.exhausted?(store),
           paused: store.is_paused,
           note: "",
           customer_name: ""
         )
         |> load_cart()}
    end
  end

  defp load_cart(socket) do
    items = Cart.items(socket.assigns.cart_token, socket.assigns.store.id)
    assign(socket, items: items, subtotal: Cart.subtotal(items))
  end

  @impl true
  def handle_event("qty", %{"key" => key, "dir" => dir}, socket) do
    items = Cart.items(socket.assigns.cart_token, socket.assigns.store.id)

    if cur = Enum.find(items, &(&1.key == key)) do
      new_qty = if dir == "inc", do: cur.qty + 1, else: max(cur.qty - 1, 1)
      Cart.set_qty(socket.assigns.cart_token, socket.assigns.store.id, key, new_qty)
    end

    {:noreply, load_cart(socket)}
  end

  def handle_event("remove", %{"key" => key}, socket) do
    Cart.remove(socket.assigns.cart_token, socket.assigns.store.id, key)
    {:noreply, load_cart(socket)}
  end

  def handle_event("note", params, socket) do
    note = Map.get(params, "note", socket.assigns.note)
    customer_name = Map.get(params, "customer_name", socket.assigns.customer_name)
    {:noreply, assign(socket, note: note, customer_name: customer_name)}
  end

  # Fired by the OrderOnTap JS hook the moment the buyer taps "Pedir por
  # WhatsApp" — records the order (so it shows in the owner's Pedidos and the
  # buyer's "Mis pedidos") while the link still opens WhatsApp from the tap.
  def handle_event("order", _params, socket) do
    %{store: store, cart_token: token, items: items, note: note, customer_name: customer_name} =
      socket.assigns

    case Orders.create_from_cart(store, token, items, note: note, customer_name: customer_name) do
      {:ok, _order} ->
        Cart.clear(token, store.id)

        {:noreply,
         socket
         |> put_flash(:info, gettext("Registramos tu pedido 🎉 Te seguirán por WhatsApp."))
         |> push_navigate(to: ~p"/orders")}

      {:error, :paused} ->
        {:noreply,
         socket
         |> assign(paused: true)
         |> put_flash(:error, gettext("Esta tienda está en pausa: puedes mirar el catálogo, pero no recibe pedidos por ahora."))}

      {:error, :exhausted} ->
        {:noreply,
         socket
         |> assign(exhausted: true)
         |> put_flash(:error, gettext("Esta tienda está completa este mes. Vuelve el primero del mes que viene."))}

      {:error, _} ->
        {:noreply, socket}
    end
  end

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :wa_href, wa_href(assigns))

    ~H"""
    <div class="mx-auto w-full max-w-2xl px-4 pb-28 pt-6">
      <.link
        navigate={~p"/#{@store.slug}"}
        class="mb-4 inline-flex items-center gap-1 text-sm text-ink-soft transition hover:text-ink"
      >
        ← {@store.name}
      </.link>

      <div class="flex items-baseline justify-between">
        <h1 class="font-display text-2xl font-bold text-ink">{gettext("Tu carrito")}</h1>
        <.link navigate={~p"/orders"} class="text-sm font-medium text-caramel-dark hover:underline">
          {gettext("Mis pedidos")} →
        </.link>
      </div>

      <div :if={@items == []} class="mt-6 rounded-2xl border border-mo-border bg-white p-8 text-center text-ink-soft">
        {gettext("Tu carrito está vacío.")}
        <.link navigate={~p"/#{@store.slug}"} class="mt-2 block font-semibold text-caramel-dark">
          {gettext("Ver los productos")}
        </.link>
      </div>

      <div :if={@items != []} class="mt-4 space-y-3">
        <div :for={it <- @items} class="flex items-center gap-3 rounded-2xl border border-mo-border bg-white p-3">
          <div class="min-w-0 flex-1">
            <p class="truncate text-sm font-semibold text-ink">{it.name}</p>
            <p :if={it.variant_name} class="text-xs text-ink-soft">{it.variant_name}</p>
            <p :if={it.slot_label} class="text-xs text-ink-muted">{it.slot_label}</p>
            <p class="mt-1 font-display text-sm font-bold text-ink">{clp(Cart.unit_price(it) * it.qty)}</p>
          </div>
          <div class="flex items-center rounded-xl border border-mo-border">
            <button type="button" phx-click="qty" phx-value-key={it.key} phx-value-dir="dec" class="px-2.5 py-1 text-ink disabled:text-ink-muted" disabled={it.qty <= 1}>−</button>
            <span class="w-7 text-center text-sm font-bold">{it.qty}</span>
            <button type="button" phx-click="qty" phx-value-key={it.key} phx-value-dir="inc" class="px-2.5 py-1 text-ink">+</button>
          </div>
          <button type="button" phx-click="remove" phx-value-key={it.key} class="px-1 text-lg text-ink-muted hover:text-danger-ink" aria-label={gettext("Eliminar")}>×</button>
        </div>

        <div class="flex items-center justify-between px-1 pt-2">
          <span class="text-sm text-ink-soft">{gettext("Subtotal")}</span>
          <span class="font-display text-lg font-bold text-ink">{clp(@subtotal)}</span>
        </div>

        <form phx-change="note">
          <input
            name="customer_name"
            type="text"
            phx-debounce="blur"
            placeholder={gettext("Tu nombre (para el pedido)")}
            value={@customer_name}
            class="mb-2 w-full rounded-xl border border-mo-border bg-white p-3 text-sm text-ink placeholder:text-ink-muted focus:border-caramel focus:outline-none"
          />
          <textarea
            name="note"
            phx-debounce="blur"
            rows="2"
            placeholder={gettext("Mensaje para la tienda (opcional)")}
            class="w-full rounded-xl border border-mo-border bg-white p-3 text-sm text-ink placeholder:text-ink-muted focus:border-caramel focus:outline-none"
          >{@note}</textarea>
        </form>
      </div>

      <div :if={@items != []} class="fixed inset-x-0 bottom-0 border-t border-mo-border bg-cream/95 p-4 backdrop-blur">
        <div class="mx-auto max-w-2xl">
          <div
            :if={@paused}
            class="flex items-center gap-2 rounded-2xl bg-warn-bg px-5 py-3.5 text-sm font-medium text-warn-ink"
          >
            ⏸ {gettext("Esta tienda está en pausa: puedes mirar el catálogo, pero no recibe pedidos por ahora.")}
          </div>
          <div
            :if={@exhausted and not @paused}
            class="flex items-center gap-2 rounded-2xl bg-warn-bg px-5 py-3.5 text-sm font-medium text-warn-ink"
          >
            ⏳ {gettext("Esta tienda está completa este mes. Vuelve el primero del mes que viene.")}
          </div>
          <a
            :if={@wa_href && !@exhausted && !@paused}
            id="wa-order"
            phx-hook="OrderOnTap"
            href={@wa_href}
            target="_blank"
            rel="noopener"
            class="flex w-full items-center justify-between rounded-2xl bg-wa px-5 py-3.5 font-semibold text-white shadow-sm transition hover:bg-wa-dark"
          >
            <span>{gettext("Pedir por WhatsApp")}</span>
            <span class="font-display font-bold">{clp(@subtotal)}</span>
          </a>
        </div>
      </div>
    </div>
    """
  end

  defp wa_href(%{items: []}), do: nil

  defp wa_href(%{store: store, items: items, subtotal: subtotal, note: note, customer_name: customer_name}) do
    lines =
      Enum.map_join(items, "\n", fn it ->
        label = it.name <> if(it.variant_name, do: " (#{it.variant_name})", else: "")
        "• #{it.qty}× #{label} · #{clp(Cart.unit_price(it) * it.qty)}"
      end)

    name_trimmed = customer_name |> String.trim()

    extras =
      []
      |> maybe_add(name_trimmed != "" and name_trimmed, &"Soy #{&1}.")
      |> maybe_add(Enum.find_value(items, & &1.slot_label), &"Para retirar: #{&1}")
      |> maybe_add(note != "" and note, &"Nota: #{&1}")

    extra_str = if extras == [], do: "", else: "\n" <> Enum.join(extras, "\n")

    msg =
      "¡Hola #{store.name}!\nQuiero hacer un pedido:\n\n#{lines}\n\nTotal: #{clp(subtotal)}#{extra_str}\n\n(Pedido vía myoning.com/#{store.slug})"

    wa_link(wa_phone(store.whatsapp_phone), msg)
  end

  defp maybe_add(list, nil, _fun), do: list
  defp maybe_add(list, false, _fun), do: list
  defp maybe_add(list, value, fun), do: list ++ [fun.(value)]
end
