defmodule MyoningApiWeb.StorefrontLive do
  @moduledoc "Public storefront for a single store at /:slug — mirrors the Flutter design."
  use MyoningApiWeb, :live_view

  alias MyoningApi.{Cart, Plans, Storefront}

  @impl true
  def mount(%{"slug" => slug}, session, socket) do
    case Storefront.resolve_slug(slug) do
      {:active, store} ->
        cart = Cart.items(session["cart_token"], store.id)
        products = Storefront.list_products_for_slug(slug)
        cover = store_cover(store, products)

        {:ok,
         assign(socket,
           moving: false,
           page_title: store.name,
           # Share preview (WhatsApp/og:): the store's pitch + its cover photo.
           meta_description: store.description || store.bio,
           meta_image: cover,
           store: store,
           products: products,
           store_image: cover,
           reviews: Storefront.list_reviews_for_slug(slug),
           tab: "products",
           exhausted: Plans.exhausted?(store),
           cart_count: Cart.count(cart),
           cart_subtotal: Cart.subtotal(cart)
         )}

      {:moving, store} ->
        # This slug moved to store.slug; show a "we moved" page with a countdown.
        if connected?(socket), do: Process.send_after(self(), :tick, 60_000)

        {:ok,
         assign(socket,
           moving: true,
           store: store,
           former_slug: slug,
           until: store.former_slug_until,
           # Pre-rendered string: HEEx change-tracking only re-renders what an
           # assign changed, so the tick must re-assign this (re-assigning the
           # unchanged @until would diff to nothing and freeze the countdown).
           countdown: countdown_text(store.former_slug_until),
           page_title: gettext("Esta tienda se mudó")
         )}

      :not_found ->
        # Real 404 (crawlers must see the status, not a soft redirect).
        raise MyoningApiWeb.NotFoundError
    end
  end

  @impl true
  def handle_event("tab", %{"tab" => tab}, socket) do
    {:noreply, assign(socket, tab: tab)}
  end

  @impl true
  def handle_info(:tick, socket) do
    # Keep the "moving" countdown fresh (the re-assign is what re-renders it).
    Process.send_after(self(), :tick, 60_000)
    {:noreply, assign(socket, countdown: countdown_text(socket.assigns.until))}
  end

  @impl true
  def render(%{moving: true} = assigns) do
    ~H"""
    <div class="mx-auto flex min-h-full w-full max-w-md flex-col justify-center px-5 py-12 text-center">
      <div class="rounded-2xl border border-mo-border bg-white p-8 shadow-sm">
        <p class="text-4xl">📦</p>
        <h1 class="mt-3 font-display text-2xl font-bold text-ink">{gettext("Esta tienda se mudó")}</h1>
        <p class="mt-2 text-sm text-ink-soft">
          <span class="font-semibold text-ink">{@store.name}</span> {gettext("ahora vive en otro link.")}
          {gettext("Este enlace dejará de funcionar en")} <span class="font-semibold text-ink">{@countdown}</span>.
        </p>
        <.link
          navigate={~p"/#{@store.slug}"}
          class="mt-5 inline-block rounded-xl bg-caramel px-5 py-3 font-semibold text-white shadow-sm transition hover:bg-caramel-dark"
        >
          {gettext("Ir a la tienda →")}
        </.link>
        <p class="mt-3 text-xs text-ink-muted">myoning.com/{@store.slug}</p>
      </div>
      <.link navigate={~p"/stores"} class="mt-6 text-sm text-ink-soft transition hover:text-ink">
        ← {gettext("Volver a la vitrina")}
      </.link>
    </div>
    """
  end

  def render(assigns) do
    ~H"""
    <div class="mx-auto w-full max-w-3xl pb-28">
      <%!-- Store header --%>
      <header class="px-4 pb-4 pt-7" style={"background-color: #{@store.bg_color};"}>
        <div class="mb-3 flex items-center justify-between">
          <.link navigate={~p"/stores"} class="text-xs font-medium text-ink-soft transition hover:text-ink">
            ← {gettext("Vitrina")}
          </.link>
          <.link
            navigate={~p"/orders"}
            class="rounded-full bg-white/60 px-3 py-1 text-xs font-medium text-ink-soft transition hover:bg-white"
          >
            {gettext("Mis pedidos")}
          </.link>
        </div>
        <div class="flex items-center gap-3">
          <div
            :if={@store_image}
            class="h-14 w-14 shrink-0 rounded-full bg-cover bg-center ring-1 ring-white/50"
            style={"background-image: url('#{@store_image}');"}
          >
          </div>
          <div
            :if={!@store_image}
            class="flex h-14 w-14 shrink-0 items-center justify-center rounded-full bg-white/70 font-display text-lg font-bold text-caramel-dark"
          >
            {initials(@store.name)}
          </div>
          <div class="min-w-0">
            <h1 class="font-display text-2xl font-semibold leading-tight text-ink">{tier_mark(@store.tier)} {@store.name}</h1>
            <p class="mt-0.5 text-xs text-ink-soft">
              <span class="font-semibold text-ink">★ {rating_str(@store.rating)}</span>
              · {count_sales(@store.sales_count)} · {count_years(@store.years_active)}
            </p>
          </div>
        </div>
        <p :if={@store.description} class="mt-3 text-sm text-ink-soft">{@store.description}</p>
        <div class="mt-3 inline-flex items-center gap-1 rounded-full bg-white/60 px-3 py-1 text-xs font-medium text-ink-soft">
          📍 {[@store.building, @store.city] |> Enum.reject(&is_nil/1) |> Enum.join(" · ")}
        </div>
      </header>

      <%!-- Tabs --%>
      <nav class="sticky top-0 z-10 flex gap-2 bg-cream px-4 py-2">
        <.tab_btn id="products" tab={@tab} label={gettext("Productos")} />
        <.tab_btn id="reviews" tab={@tab} label={gettext("Reseñas (%{count})", count: @store.review_count)} />
        <.tab_btn id="about" tab={@tab} label={gettext("Sobre")} />
      </nav>

      <div
        :if={@exhausted}
        class="mx-4 mt-3 flex items-center gap-2 rounded-xl bg-warn-bg p-3 text-sm text-warn-ink"
      >
        ⏳ {gettext("Esta tienda está completa este mes. Vuelve el primero del mes que viene.")}
      </div>

      <%!-- Productos --%>
      <section :if={@tab == "products"} class="px-4 pt-4">
        <div :if={@products == []} class="rounded-2xl border border-mo-border bg-white p-6 text-center text-ink-soft">
          {gettext("Esta tienda aún no tiene productos publicados.")}
        </div>
        <div class="grid grid-cols-2 gap-3">
          <.product_card :for={p <- @products} store={@store} product={p} exhausted={@exhausted} />
        </div>
      </section>

      <%!-- Reseñas --%>
      <section :if={@tab == "reviews"} class="space-y-3 px-4 pt-4">
        <div :if={@reviews == []} class="rounded-2xl border border-mo-border bg-white p-6 text-center text-ink-soft">
          {gettext("Aún no hay reseñas. ¡Sé la primera en pedir!")}
        </div>
        <article :for={r <- @reviews} class="rounded-2xl border border-mo-border bg-white p-4">
          <div class="flex items-center gap-2">
            <div class="flex h-9 w-9 items-center justify-center rounded-full bg-caramel-soft text-xs font-bold text-caramel-dark">
              {r.author_initials}
            </div>
            <div class="min-w-0 flex-1">
              <p class="text-sm font-semibold text-ink">{r.author_name}</p>
              <p class="text-xs text-ink-muted">{r.product_name}</p>
            </div>
            <span class="text-sm text-star">{stars(r.rating)}</span>
          </div>
          <p class="mt-3 text-sm text-ink-soft">{r.text}</p>
          <div :if={r.reply} class="mt-3 rounded-lg bg-cream-soft p-3 text-xs italic text-ink-soft">
            ↩ {r.reply}
          </div>
        </article>
      </section>

      <%!-- Sobre --%>
      <section :if={@tab == "about"} class="px-4 pt-4">
        <h2 class="font-display text-lg font-semibold text-ink">{gettext("Sobre")}</h2>
        <p :if={@store.bio} class="mt-3 text-sm leading-relaxed text-ink-soft">{@store.bio}</p>
        <.about_block :if={@store.opening_days != [] or @store.pickup_hours} label={gettext("Atención")}>
          <span :if={@store.opening_days != []}>{gettext("Días:")} {Enum.join(@store.opening_days, ", ")}<br /></span>
          <span :if={@store.pickup_hours}>{gettext("Horario de retiro:")} {@store.pickup_hours}</span>
        </.about_block>
        <.about_block :if={@store.policy} label={gettext("Política")}>{@store.policy}</.about_block>
        <p class="mt-6 text-sm text-ink-muted underline">{gettext("Reportar tienda")}</p>
      </section>

      <p :if={Plans.watermark?(@store.tier)} class="mt-8 pb-2 text-center text-xs text-ink-muted">
        {gettext("Hecho con 🧡 en")} <span class="font-semibold">myoning</span>
      </p>

      <%!-- Sticky cart CTA --%>
      <div
        :if={@cart_count > 0}
        class="fixed inset-x-0 bottom-0 border-t border-mo-border bg-cream/95 p-4 backdrop-blur"
      >
        <.link
          navigate={~p"/#{@store.slug}/cart"}
          class="mx-auto flex max-w-3xl items-center justify-between rounded-2xl bg-caramel px-5 py-3.5 font-semibold text-white shadow-sm transition hover:bg-caramel-dark"
        >
          <span>{gettext("Ver carrito")} · {count_items(@cart_count)}</span>
          <span class="font-display font-bold">{clp(@cart_subtotal)}</span>
        </.link>
      </div>
    </div>
    """
  end

  attr :id, :string, required: true
  attr :tab, :string, required: true
  attr :label, :string, required: true

  defp tab_btn(assigns) do
    ~H"""
    <button
      type="button"
      phx-click="tab"
      phx-value-tab={@id}
      class={[
        "rounded-full px-3 py-1.5 text-xs transition",
        @tab == @id && "bg-caramel-soft font-bold text-caramel-dark",
        @tab != @id && "font-medium text-ink-soft hover:text-ink"
      ]}
    >
      {@label}
    </button>
    """
  end

  attr :store, :map, required: true
  attr :product, :map, required: true
  attr :exhausted, :boolean, default: false

  defp product_card(assigns) do
    assigns =
      assign(assigns,
        badge: status_badge(assigns.product.status),
        blocked: soldout?(assigns.product) or assigns.exhausted
      )

    ~H"""
    <%!-- Blocked (soldout / leads exhausted): not tappable, dimmed. --%>
    <div
      :if={@blocked}
      class="block overflow-hidden rounded-2xl border border-mo-border bg-white opacity-55"
    >
      <.product_card_inner product={@product} badge={@badge} />
    </div>
    <.link
      :if={!@blocked}
      navigate={~p"/#{@store.slug}/p/#{@product.id}"}
      class="block overflow-hidden rounded-2xl border border-mo-border bg-white transition hover:-translate-y-0.5 hover:shadow-md"
    >
      <.product_card_inner product={@product} badge={@badge} />
    </.link>
    """
  end

  attr :product, :map, required: true
  attr :badge, :any, required: true

  defp product_card_inner(assigns) do
    ~H"""
    <div :if={has_image?(@product)} class="aspect-square w-full" style={product_bg(@product)}></div>
    <div
      :if={!has_image?(@product)}
      class="flex aspect-square w-full items-center justify-center"
      style={gradient_css(@product.gradient)}
    >
      <span class="text-5xl">{product_emoji(@product.name)}</span>
    </div>
    <div class="p-3">
      <h3 class="line-clamp-2 text-sm font-semibold text-ink">{@product.name}</h3>
      <span
        :if={@badge}
        class={["mt-1 inline-block rounded-full px-2 py-0.5 text-[10px] font-semibold", elem(@badge, 1)]}
      >
        {elem(@badge, 0)}
      </span>
      <p class="mt-1 font-display text-base font-bold text-ink">{clp(@product.price)}</p>
    </div>
    """
  end

  attr :label, :string, required: true
  slot :inner_block, required: true

  defp about_block(assigns) do
    ~H"""
    <div class="mt-5">
      <p class="text-[10px] font-bold uppercase tracking-[0.12em] text-ink-muted">{@label}</p>
      <p class="mt-1.5 text-sm text-ink-soft">{render_slot(@inner_block)}</p>
    </div>
    """
  end

  # The store's avatar source: its own photo, else a product photo, else nil
  # (the header falls back to initials).
  defp store_cover(%{image_url: u}, _products) when is_binary(u) and u != "", do: u

  defp store_cover(_store, products),
    do: Enum.find_value(products, fn p -> if has_image?(p), do: p.image_url end)

  defp stars(n) when is_integer(n) and n >= 0 and n <= 5,
    do: String.duplicate("★", n) <> String.duplicate("☆", 5 - n)

  defp stars(_), do: "★★★★★"

  # ---- localized counts ------------------------------------------------

  defp count_sales(n), do: ngettext("%{count} venta", "%{count} ventas", n || 0)

  defp count_years(n),
    do: ngettext("%{count} año en el edificio", "%{count} años en el edificio", n || 0)

  defp count_items(n), do: ngettext("%{count} ítem", "%{count} ítems", n || 0)
end
