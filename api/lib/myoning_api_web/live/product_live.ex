defmodule MyoningApiWeb.ProductLive do
  @moduledoc "Product detail at /:slug/p/:id — options + add to cart, like Flutter."
  use MyoningApiWeb, :live_view

  alias MyoningApi.{Cart, Plans, Storefront}

  @impl true
  def mount(%{"slug" => slug, "id" => id}, session, socket) do
    store = Storefront.get_store_by_slug(slug)
    product = store && Storefront.get_product_for_slug(slug, id)

    if product do
      # A paused or exhausted store blocks ordering here too — the storefront
      # hides the links, but direct URLs must not bypass the gates.
      exhausted = Plans.exhausted?(store)
      paused = store.is_paused

      {:ok,
       assign(socket,
         page_title: product.name,
         # Share preview: the product's pitch + photo (store's as fallback).
         meta_description: product.description || store.description,
         meta_image: if(has_image?(product), do: product.image_url),
         store: store,
         product: product,
         cart_token: session["cart_token"],
         variant: default_variant(product.variants),
         slot: default_slot(product.pickup_slots),
         qty: 1,
         exhausted: exhausted,
         paused: paused,
         blocked: soldout?(product) or exhausted or paused
       )}
    else
      {:ok,
       socket
       |> put_flash(:error, gettext("Ese producto no existe."))
       |> push_navigate(to: ~p"/#{slug}")}
    end
  end

  defp default_variant([]), do: nil
  defp default_variant(vs), do: Enum.find(vs, & &1.is_default) || hd(vs)
  defp default_slot([]), do: nil
  defp default_slot(ss), do: Enum.find(ss, & &1.available) || hd(ss)

  @impl true
  def handle_event("variant", %{"id" => id}, socket) do
    v = Enum.find(socket.assigns.product.variants, &(&1.id == id and &1.in_stock))
    {:noreply, assign(socket, variant: v || socket.assigns.variant)}
  end

  def handle_event("slot", %{"id" => id}, socket) do
    s = Enum.find(socket.assigns.product.pickup_slots, &(&1.id == id and &1.available))
    {:noreply, assign(socket, slot: s || socket.assigns.slot)}
  end

  def handle_event("qty", %{"dir" => dir}, socket) do
    cap = qty_cap(socket.assigns.product)
    qty = if dir == "inc", do: min(socket.assigns.qty + 1, cap), else: max(socket.assigns.qty - 1, 1)
    {:noreply, assign(socket, qty: qty)}
  end

  def handle_event("add", _params, %{assigns: %{blocked: true}} = socket),
    do: {:noreply, socket}

  def handle_event("add", _params, %{assigns: a} = socket) do
    item = %{
      key: "#{a.product.id}|#{a.variant && a.variant.id}|#{a.slot && a.slot.id}",
      product_id: a.product.id,
      name: a.product.name,
      price: a.product.price,
      qty: a.qty,
      variant_id: a.variant && a.variant.id,
      variant_name: a.variant && a.variant.name,
      price_delta: (a.variant && a.variant.price_delta) || 0,
      slot_label: a.slot && "#{a.slot.day_label} · #{a.slot.hours}"
    }

    Cart.add(a.cart_token, a.store.id, item)

    {:noreply,
     socket
     |> put_flash(:info, gettext("Agregado: %{name}", name: a.product.name))
     |> push_navigate(to: ~p"/#{a.store.slug}")}
  end

  # stock == 0 means "not managed" (soldout is a manual STATUS, not derived),
  # so an unset stock must not silently lock buyers to qty 1 — cap generously.
  defp qty_cap(%{stock: stock}) when is_integer(stock) and stock > 0, do: stock
  defp qty_cap(_product), do: 99

  defp unit(%{product: p, variant: v}), do: p.price + ((v && v.price_delta) || 0)

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :total, unit(assigns) * assigns.qty)

    ~H"""
    <div class="mx-auto w-full max-w-2xl px-4 pb-28 pt-6">
      <.link
        navigate={~p"/#{@store.slug}"}
        class="mb-4 inline-flex items-center gap-1 text-sm text-ink-soft transition hover:text-ink"
      >
        ← {@store.name}
      </.link>

      <div :if={has_image?(@product)} class="h-60 w-full rounded-3xl" style={product_bg(@product)}></div>
      <div
        :if={!has_image?(@product)}
        class="flex h-60 w-full items-center justify-center rounded-3xl"
        style={gradient_css(@product.gradient)}
      >
        <span class="text-7xl">{product_emoji(@product.name)}</span>
      </div>

      <div class="mt-5 flex items-start justify-between gap-3">
        <h1 class="font-display text-2xl font-bold text-ink">{@product.name}</h1>
        <span
          :if={status_badge(@product.status)}
          class={["shrink-0 rounded-full px-2 py-0.5 text-[11px] font-semibold", elem(status_badge(@product.status), 1)]}
        >
          {elem(status_badge(@product.status), 0)}
        </span>
      </div>
      <p class="mt-1 font-display text-2xl font-bold text-caramel-dark">{clp(unit(assigns))}</p>
      <p :if={@product.description} class="mt-4 leading-relaxed text-ink-soft">{@product.description}</p>

      <%!-- Variants --%>
      <div :if={@product.variants != []} class="mt-6">
        <p class="text-[10px] font-bold uppercase tracking-[0.12em] text-ink-muted">{gettext("Tamaño")}</p>
        <div class="mt-2 flex flex-wrap gap-2">
          <button
            :for={v <- @product.variants}
            type="button"
            phx-click="variant"
            phx-value-id={v.id}
            disabled={not v.in_stock}
            class={[
              "rounded-full border px-4 py-2 text-xs transition",
              @variant && @variant.id == v.id && "border-caramel-dark bg-caramel-soft font-bold text-caramel-dark",
              !(@variant && @variant.id == v.id) && "border-mo-border bg-white text-ink",
              not v.in_stock && "opacity-40"
            ]}
          >
            {v.name}{variant_delta(v)}
          </button>
        </div>
      </div>

      <%!-- Pickup slots --%>
      <div :if={@product.pickup_slots != []} class="mt-6">
        <p class="text-[10px] font-bold uppercase tracking-[0.12em] text-ink-muted">{gettext("Cuándo retirar")}</p>
        <div class="mt-2 flex gap-2 overflow-x-auto pb-1">
          <button
            :for={s <- @product.pickup_slots}
            type="button"
            phx-click="slot"
            phx-value-id={s.id}
            disabled={not s.available}
            class={[
              "shrink-0 rounded-xl border px-3 py-2 text-left transition",
              @slot && @slot.id == s.id && "border-caramel-dark bg-caramel-soft",
              !(@slot && @slot.id == s.id) && "border-mo-border bg-white",
              not s.available && "opacity-40"
            ]}
          >
            <span class="block text-xs font-bold text-ink">{s.day_label}</span>
            <span class="block text-xs text-ink-soft">{s.hours}</span>
          </button>
        </div>
      </div>

      <%!-- Quantity --%>
      <div class="mt-6 flex items-center gap-4">
        <p class="text-[10px] font-bold uppercase tracking-[0.12em] text-ink-muted">{gettext("Cantidad")}</p>
        <div class="flex items-center rounded-xl border border-mo-border bg-white">
          <button type="button" phx-click="qty" phx-value-dir="dec" class="px-3 py-1.5 text-lg text-ink disabled:text-ink-muted" disabled={@qty <= 1}>−</button>
          <span class="w-8 text-center text-sm font-bold">{@qty}</span>
          <button type="button" phx-click="qty" phx-value-dir="inc" class="px-3 py-1.5 text-lg text-ink">+</button>
        </div>
      </div>

      <%!-- Sticky add-to-cart --%>
      <div class="fixed inset-x-0 bottom-0 border-t border-mo-border bg-cream/95 p-4 backdrop-blur">
        <div class="mx-auto max-w-2xl">
          <button
            :if={!@blocked}
            type="button"
            phx-click="add"
            class="flex w-full items-center justify-between rounded-2xl bg-caramel px-5 py-3.5 font-semibold text-white shadow-sm transition hover:bg-caramel-dark"
          >
            <span>{gettext("Agregar al carrito")}{if @qty > 1, do: " · #{@qty}"}</span>
            <span class="font-display font-bold">{clp(@total)}</span>
          </button>
          <p :if={@blocked} class="text-center text-sm font-medium text-ink-muted">
            {cond do
              @paused -> gettext("Esta tienda está en pausa: puedes mirar el catálogo, pero no recibe pedidos por ahora.")
              @exhausted -> gettext("Esta tienda está completa este mes. Vuelve el primero del mes que viene.")
              true -> gettext("Producto agotado")
            end}
          </p>
        </div>
      </div>
    </div>
    """
  end

  defp variant_delta(%{price_delta: 0}), do: ""
  defp variant_delta(%{price_delta: d}) when d > 0, do: " +#{clp(d)}"
  defp variant_delta(%{price_delta: d}), do: " −#{clp(abs(d))}"
end
