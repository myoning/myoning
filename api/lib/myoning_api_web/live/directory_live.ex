defmodule MyoningApiWeb.DirectoryLive do
  @moduledoc """
  Public store directory (Vitrina) at `/` and `/stores`, plus grouping pages at
  `/category/:slug`. Mirrors the Flutter mobile feed: hero + quick filters
  (search + pills, in-page), then varied sections — "lo más pedido" carousel,
  barrio tiles, category tiles, and an all-stores list.

  Barrio and category tiles are **real links** to `/category/:slug` (a comuna or
  a category), so the browser back button returns to the home instead of the
  in-page filter swallowing it. A store can sit in several groupings (its
  category, its comuna, later its building), so the namespace is shared.
  """
  use MyoningApiWeb, :live_view

  alias MyoningApi.Storefront

  # Pill ids are English (state values); labels are localized at render time
  # via pill_label/1 (a module attribute would freeze the locale at compile).
  @pills ~w(open_now glutenfree vegan)
  @barrio_colors ~w(#F5E1C8 #F5D9D0 #D9E8D3 #D3E0E8 #E8D3E0 #EDE6D0)

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(
       page_title: gettext("Vitrina") <> " · myoning",
       query: "",
       pill: nil,
       all: Storefront.directory_stores(),
       pills: @pills,
       category_label: nil,
       category_stores: []
     )
     |> recompute()}
  end

  # `/category/:slug` reuses this LiveView; resolve the grouping on every
  # (live-)navigation so back/forward Just Work.
  @impl true
  def handle_params(%{"slug" => slug}, _uri, %{assigns: %{live_action: :category}} = socket) do
    label = grouping_label(socket.assigns.all, slug)
    stores = Enum.filter(socket.assigns.all, &grouping_match?(&1, slug))

    {:noreply,
     assign(socket,
       category_slug: slug,
       category_label: label,
       category_stores: stores,
       page_title: "#{label} · myoning"
     )}
  end

  def handle_params(_params, _uri, socket), do: {:noreply, socket}

  defp recompute(socket) do
    %{all: all, query: q, pill: pill} = socket.assigns

    assign(socket,
      filtered: filter_stores(all, q, pill),
      filtering?: q != "" or pill != nil,
      barrios: facet_barrios(all),
      categories: facet_categories(all),
      most: Enum.take(all, 6)
    )
  end

  @impl true
  def handle_event("search", %{"q" => q}, socket),
    do: {:noreply, socket |> assign(query: q) |> recompute()}

  def handle_event("pill", %{"pill" => p}, socket),
    do: {:noreply, socket |> assign(pill: toggle(socket.assigns.pill, p)) |> recompute()}

  def handle_event("clear", _params, socket),
    do: {:noreply, socket |> assign(query: "", pill: nil) |> recompute()}

  defp toggle(current, value), do: if(current == value, do: nil, else: value)

  # ---- localized labels & counts --------------------------------------

  defp pill_label("open_now"), do: gettext("Abiertas ahora")
  defp pill_label("glutenfree"), do: gettext("Sin gluten")
  defp pill_label("vegan"), do: gettext("Vegana")

  defp count_stores(n), do: ngettext("%{count} tienda", "%{count} tiendas", n)
  defp count_sales(n), do: ngettext("%{count} venta", "%{count} ventas", n)

  defp filter_stores(all, q, pill) do
    q = q |> to_string() |> String.trim() |> String.downcase()

    Enum.filter(all, fn s ->
      (q == "" or
         String.contains?(
           String.downcase("#{s.name} #{s.description} #{s.city} #{s.category}"),
           q
         )) and
        pill_match(pill, s)
    end)
  end

  defp pill_match(nil, _), do: true
  defp pill_match("open_now", s), do: open_now?(s)
  defp pill_match("glutenfree", s), do: "sin gluten" in (s.tags || [])
  defp pill_match("vegan", s), do: "vegano" in (s.tags || [])
  defp pill_match(_, _), do: true

  # ---- groupings (barrio / category) ----------------------------------

  defp facet_barrios(all) do
    all
    |> Enum.group_by(&(&1.city || "Otros"))
    |> Enum.map(fn {city, ss} ->
      %{name: city, count: length(ss), slug: slugify(city), image: Enum.find_value(ss, & &1.cover_image)}
    end)
    |> Enum.sort_by(& &1.count, :desc)
    |> Enum.with_index()
    |> Enum.map(fn {b, i} -> Map.put(b, :color, Enum.at(@barrio_colors, rem(i, length(@barrio_colors)))) end)
  end

  defp facet_categories(all) do
    all
    |> Enum.reject(&is_nil(&1.category))
    |> Enum.group_by(& &1.category)
    |> Enum.map(fn {c, ss} ->
      %{name: c, count: length(ss), emoji: category_emoji(c), slug: slugify(c), image: Enum.find_value(ss, & &1.cover_image)}
    end)
    |> Enum.sort_by(& &1.count, :desc)
  end

  # A store belongs to the grouping if its category OR its comuna slugifies to it.
  defp grouping_match?(s, slug),
    do: slug != "" and (slugify(s.category) == slug or slugify(s.city) == slug)

  # Display name for a slug: the first matching store's original value, else a
  # humanized fallback.
  defp grouping_label(all, slug) do
    Enum.find_value(all, humanize(slug), fn s ->
      cond do
        slugify(s.category) == slug -> s.category
        slugify(s.city) == slug -> s.city
        true -> nil
      end
    end)
  end

  defp slugify(value), do: MyoningApi.Slug.slugify(value)

  defp humanize(slug),
    do: slug |> String.split("-", trim: true) |> Enum.map_join(" ", &String.capitalize/1)

  defp category_emoji("Tortas"), do: "🍰"
  defp category_emoji("Empanadas"), do: "🥟"
  defp category_emoji("Galletas"), do: "🍪"
  defp category_emoji("Panadería"), do: "🥖"
  defp category_emoji("Café & bebidas"), do: "☕"
  defp category_emoji("Sushi"), do: "🍣"
  defp category_emoji("Plantas"), do: "🪴"
  defp category_emoji("Conservas"), do: "🍯"
  defp category_emoji("Velas"), do: "🕯️"
  defp category_emoji(_), do: "🍲"

  defp open_now?(%{opening_days: days}) when days in [nil, []], do: true

  defp open_now?(%{opening_days: days}) do
    today = es_day(Date.day_of_week(Date.utc_today())) |> String.slice(0, 3)
    # Owner data carries accents ("Miércoles", "Sábado"); slugify folds them so
    # the match doesn't silently fail on Wednesdays/Saturdays.
    Enum.any?(days, &String.starts_with?(MyoningApi.Slug.slugify(&1), today))
  end

  defp es_day(1), do: "lunes"
  defp es_day(2), do: "martes"
  defp es_day(3), do: "miercoles"
  defp es_day(4), do: "jueves"
  defp es_day(5), do: "viernes"
  defp es_day(6), do: "sabado"
  defp es_day(7), do: "domingo"

  @impl true
  def render(%{live_action: :category} = assigns) do
    ~H"""
    <div class="mx-auto w-full max-w-3xl px-4 pb-16 pt-8">
      <.link
        navigate={~p"/"}
        class="mb-4 inline-flex items-center gap-1 text-sm text-ink-soft transition hover:text-ink"
      >
        ← {gettext("Volver a la vitrina")}
      </.link>

      <header class="mb-5">
        <p class="text-xs font-semibold uppercase tracking-[0.18em] text-caramel-dark">{gettext("Categoría")}</p>
        <h1 class="mt-1 font-display text-3xl font-bold leading-tight text-ink">{@category_label}</h1>
        <p class="mt-1 text-sm text-ink-soft">
          {count_stores(length(@category_stores))}
        </p>
      </header>

      <div
        :if={@category_stores == []}
        class="rounded-2xl border border-mo-border bg-white p-8 text-center text-ink-soft"
      >
        {gettext("Todavía no hay tiendas en esta categoría.")}
      </div>

      <div class="space-y-2.5">
        <.store_row :for={s <- @category_stores} store={s} />
      </div>
    </div>
    """
  end

  def render(assigns) do
    ~H"""
    <div class="mx-auto w-full max-w-3xl px-4 pb-16 pt-8">
      <header class="mb-5 flex items-start justify-between gap-3">
        <div>
          <p class="text-xs font-semibold uppercase tracking-[0.18em] text-caramel-dark">{gettext("Vitrina")}</p>
          <h1 class="mt-1 font-display text-3xl font-bold leading-tight text-ink">
            {gettext("¿Qué está horneando tu barrio?")}
          </h1>
        </div>
        <div class="flex flex-col gap-2">
          <.link
            navigate={~p"/orders"}
            class="mt-1 shrink-0 rounded-full border border-mo-border bg-white px-3 py-1.5 text-xs font-medium text-ink-soft transition hover:border-caramel hover:text-caramel-dark"
          >
            {gettext("Mis pedidos")}
          </.link>
          <a
            href={if Gettext.get_locale(MyoningApiWeb.Gettext) == "en", do: "?lang=es", else: "?lang=en"}
            class="mt-1 shrink-0 rounded-full border border-mo-border bg-white px-3 py-1.5 text-xs font-medium text-ink-soft transition hover:border-caramel hover:text-caramel-dark"
          >
            {if Gettext.get_locale(MyoningApiWeb.Gettext) == "en", do: "ES", else: "EN"}
          </a>
        </div>
      </header>

      <form phx-change="search" class="mb-3">
        <input
          type="text"
          name="q"
          value={@query}
          phx-debounce="250"
          placeholder={gettext("Buscar tienda, producto, barrio…")}
          class="w-full rounded-full border border-mo-border bg-white px-4 py-2.5 text-sm text-ink placeholder:text-ink-muted focus:border-caramel focus:outline-none"
        />
      </form>

      <div class="flex flex-wrap gap-2">
        <button
          :for={id <- @pills}
          type="button"
          phx-click="pill"
          phx-value-pill={id}
          class={[
            "rounded-full border px-3 py-1.5 text-xs transition",
            @pill == id && "border-caramel-dark bg-caramel-soft font-bold text-caramel-dark",
            @pill != id && "border-mo-border bg-white text-ink-soft"
          ]}
        >
          {pill_label(id)}
        </button>
      </div>

      <%!-- ── Filtered results (search / pills, in-page) ── --%>
      <div :if={@filtering?} class="mt-6">
        <div class="mb-3 flex items-center justify-between">
          <p class="text-sm text-ink-soft">
            {count_stores(length(@filtered))}
          </p>
          <button type="button" phx-click="clear" class="text-xs font-semibold text-caramel-dark">{gettext("Limpiar")}</button>
        </div>
        <div :if={@filtered == []} class="rounded-2xl border border-mo-border bg-white p-8 text-center text-ink-soft">
          {gettext("No encontramos tiendas con eso.")}
        </div>
        <div class="space-y-2.5">
          <.store_row :for={s <- @filtered} store={s} />
        </div>
      </div>

      <%!-- ── Default browse: varied sections ── --%>
      <div :if={!@filtering?}>
        <div :if={@all == []} class="mt-6 rounded-2xl border border-mo-border bg-white p-8 text-center text-ink-soft">
          {gettext("Todavía no hay tiendas publicadas.")}
        </div>

        <%!-- 1 · Lo más pedido (carousel) --%>
        <section :if={@all != []} class="mt-8">
          <.section_head eyebrow={gettext("Esta semana")} title={gettext("Lo más pedido en tu zona")} />
          <div class="flex gap-4 overflow-x-auto pb-2">
            <div :for={s <- @most} class="w-64 shrink-0">
              <.store_card store={s} />
            </div>
          </div>
        </section>

        <%!-- 2 · Por barrio (tiles → /category/:slug) --%>
        <section :if={@barrios != []} class="mt-8">
          <.section_head eyebrow={gettext("Por barrio")} title={gettext("Tu barrio primero")} />
          <div class="grid grid-cols-2 gap-3">
            <.link
              :for={b <- @barrios}
              navigate={~p"/category/#{b.slug}"}
              class="flex items-center justify-between rounded-2xl border border-mo-border bg-white p-4 text-left transition hover:border-caramel"
            >
              <span>
                <span class="block text-sm font-semibold text-ink">{b.name}</span>
                <span class="block text-xs text-ink-muted">{count_stores(b.count)}</span>
              </span>
              <span
                :if={b.image}
                class="h-12 w-12 shrink-0 rounded-xl bg-cover bg-center"
                style={"background-image: url('#{b.image}');"}
              >
              </span>
              <span :if={!b.image} class="h-12 w-12 shrink-0 rounded-xl" style={"background-color: #{b.color};"}></span>
            </.link>
          </div>
        </section>

        <%!-- 3 · Por categoría (tiles → /category/:slug) --%>
        <section :if={@categories != []} class="mt-8">
          <.section_head eyebrow={gettext("Por categoría")} title={gettext("¿Qué te late?")} />
          <div class="grid grid-cols-2 gap-3 sm:grid-cols-3">
            <.link
              :for={c <- @categories}
              navigate={~p"/category/#{c.slug}"}
              class="rounded-2xl border border-mo-border bg-white p-4 text-left transition hover:border-caramel"
            >
              <span
                :if={c.image}
                class="block h-9 w-9 rounded-lg bg-cover bg-center"
                style={"background-image: url('#{c.image}');"}
              >
              </span>
              <span :if={!c.image} class="flex h-9 w-9 items-center justify-center rounded-lg bg-cream-soft text-lg">{c.emoji}</span>
              <span class="mt-2 block text-sm font-semibold text-ink">{c.name}</span>
              <span class="block text-xs text-ink-muted">{count_stores(c.count)}</span>
            </.link>
          </div>
        </section>

        <%!-- 4 · Todas (list) --%>
        <section :if={@all != []} class="mt-8">
          <.section_head eyebrow={gettext("Todas las tiendas")} title={gettext("Cerca tuyo")} />
          <div class="space-y-2.5">
            <.store_row :for={s <- @all} store={s} />
          </div>
        </section>

        <.link
          navigate={~p"/admin/new"}
          class="mt-10 block rounded-2xl bg-caramel-soft p-5 text-center transition hover:brightness-95"
        >
          <p class="font-display text-lg font-semibold text-ink">{gettext("¿Vendes algo rico?")}</p>
          <p class="mt-1 text-sm text-ink-soft">{gettext("Arma tu tienda y comparte tu link →")}</p>
        </.link>
      </div>
    </div>
    """
  end

  attr :eyebrow, :string, required: true
  attr :title, :string, required: true

  defp section_head(assigns) do
    ~H"""
    <p class="text-[10px] font-bold uppercase tracking-[0.14em] text-caramel-dark">{@eyebrow}</p>
    <h2 class="mb-3 font-display text-xl font-semibold text-ink">{@title}</h2>
    """
  end

  attr :store, :map, required: true

  defp store_card(assigns) do
    assigns = assign(assigns, :open, open_now?(assigns.store))

    ~H"""
    <.link
      navigate={~p"/#{@store.slug}"}
      class="group block overflow-hidden rounded-2xl border border-mo-border bg-white transition hover:-translate-y-0.5 hover:shadow-md"
    >
      <div
        :if={@store.cover_image}
        class="h-28 bg-cover bg-center"
        style={"background-image: url('#{@store.cover_image}');"}
      >
      </div>
      <div
        :if={!@store.cover_image}
        class="flex h-28 items-center justify-center text-5xl"
        style={"background-color: #{@store.bg_color};"}
      >
        {@store.emoji}
      </div>
      <div class="p-4">
        <div class="flex items-start justify-between gap-2">
          <h3 class="font-display text-lg font-semibold leading-tight text-ink">{tier_mark(@store.tier)} {@store.name}</h3>
          <span :if={@open} class="shrink-0 rounded-full bg-success-bg px-2 py-0.5 text-xs font-semibold text-success-ink">{gettext("Abierta")}</span>
        </div>
        <p class="mt-1 text-xs text-ink-muted"><span :if={@store.category}>{@store.category} · </span>{@store.city}</p>
        <p class="mt-1 text-xs text-ink-soft">★ {rating_str(@store.rating)} · {count_sales(@store.sales_count)}</p>
      </div>
    </.link>
    """
  end

  attr :store, :map, required: true

  defp store_row(assigns) do
    assigns = assign(assigns, :open, open_now?(assigns.store))

    ~H"""
    <.link
      navigate={~p"/#{@store.slug}"}
      class="flex items-center gap-3 rounded-2xl border border-mo-border bg-white p-3 transition hover:border-caramel"
    >
      <span
        :if={@store.cover_image}
        class="h-11 w-11 shrink-0 rounded-xl bg-cover bg-center"
        style={"background-image: url('#{@store.cover_image}');"}
      >
      </span>
      <span
        :if={!@store.cover_image}
        class="flex h-11 w-11 shrink-0 items-center justify-center rounded-xl text-2xl"
        style={"background-color: #{@store.bg_color};"}
      >
        {@store.emoji}
      </span>
      <span class="min-w-0 flex-1">
        <span class="block truncate text-sm font-semibold text-ink">{tier_mark(@store.tier)} {@store.name}</span>
        <span class="block truncate text-xs text-ink-muted">
          <span :if={@store.category}>{@store.category} · </span>{@store.city} · <span class="font-semibold text-ink-soft">★ {rating_str(@store.rating)}</span>
        </span>
      </span>
      <span class={["h-2.5 w-2.5 shrink-0 rounded-full", @open && "bg-wa", !@open && "bg-mo-border"]}></span>
    </.link>
    """
  end
end
