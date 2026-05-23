defmodule MyoningApi.Storefront.Scenarios do
  @moduledoc """
  Named catalog of edge-case storefronts — the single source of truth for
  both the automated edge-case tests and the staging demo seed.

  Each builder inserts a store (plus children) that pins one boundary of the
  store/product domain. Slugs are stable and `demo-` prefixed so staging URLs
  are predictable (staging.myoning.com/demo-typical) and so a purge can target
  them precisely. Used by `mix myoning.seed_demo` and the edge-case tests.

  Re-runnable: a builder is a no-op if its slug already exists.
  """

  import Ecto.Query
  alias MyoningApi.Repo

  alias MyoningApi.Storefront.{
    Store,
    Product,
    ProductVariant,
    ProductPickupSlot,
    Review
  }

  @slugs ~w(demo-empty demo-single demo-typical demo-max demo-paused
            demo-unicode demo-long demo-minimal demo-near-cap demo-rich
            demo-prices demo-statuses demo-invisible)

  @doc "Every scenario slug — used by the staging purge and sanity checks."
  def slugs, do: @slugs

  @doc "Insert the whole catalog. Returns the inserted/extant stores."
  def seed_all do
    [
      &empty/0,
      &single/0,
      &typical/0,
      &max_catalog/0,
      &paused/0,
      &unicode/0,
      &long_text/0,
      &minimal/0,
      &near_cap/0,
      &rich_product/0,
      &price_boundaries/0,
      &all_statuses/0,
      &invisible_mix/0
    ]
    |> Enum.map(& &1.())
  end

  @doc "Delete every demo store (children cascade via on_delete: :delete_all)."
  def purge_all do
    {count, _} = Repo.delete_all(from s in Store, where: s.slug in @slugs)
    count
  end

  # --- scenarios ---------------------------------------------------------

  def empty, do: ensure("demo-empty", %{name: "Tienda vacía"})

  def single do
    ensure("demo-single", %{name: "Un solo producto"}, fn s ->
      product(s, %{name: "Único producto", price: 10_000, position: 1})
    end)
  end

  def typical do
    ensure("demo-typical", %{name: "Tienda típica", emoji: "🍰", rating: dec("4.8"), review_count: 3}, fn s ->
      product(s, %{name: "Disponible", price: 18_000, status: "available", position: 1})
      product(s, %{name: "Poco stock", price: 9_500, status: "lowstock", stock: 2, position: 2})
      product(s, %{name: "Agotado", price: 12_000, status: "soldout", stock: 0, position: 3})
      review(s, %{author_name: "Camila Rojas", author_initials: "CR", rating: 5, text: "Lo mejor del edificio.", reply: "Gracias ❤️", days_ago: 4})
      review(s, %{author_name: "Joaquín Vera", author_initials: "JV", rating: 5, text: "Encargué de nuevo al otro día.", days_ago: 9})
      review(s, %{author_name: "María Pizarro", author_initials: "MP", rating: 4, text: "Ricas, un poco blandas.", days_ago: 14})
    end)
  end

  def max_catalog do
    ensure("demo-max", %{name: "Catálogo enorme"}, fn s ->
      for i <- 1..40 do
        product(s, %{name: "Producto #{i}", price: 1_000 * i, position: i})
      end
    end)
  end

  def paused do
    ensure("demo-paused", %{name: "Tienda pausada", is_paused: true}, fn s ->
      product(s, %{name: "Producto en pausa", price: 5_000, position: 1})
    end)
  end

  def unicode do
    ensure("demo-unicode", %{name: "Ñoñería ✨ áéíóú", description: "Tildes, ñ y emoji 🍞🥐 — ¿prueba? ¡sí!"}, fn s ->
      product(s, %{name: "Pan piñón 🌰", description: "Niños, años, mañana", price: 3_500, position: 1})
    end)
  end

  def long_text do
    long = String.duplicate("texto larguísimo que no debería romper el layout ", 20)

    ensure("demo-long", %{name: String.duplicate("Nombre muy largo ", 8), description: long, bio: long}, fn s ->
      product(s, %{name: String.duplicate("Producto de nombre interminable ", 6), description: long, price: 7_000, position: 1})
    end)
  end

  def minimal, do: ensure("demo-minimal", %{name: "Mínima"})

  def near_cap, do: ensure("demo-near-cap", %{name: "Casi al tope", leads_used: 998, leads_cap: 1_000})

  def rich_product do
    ensure("demo-rich", %{name: "Producto completo"}, fn s ->
      p = product(s, %{name: "Torta con todo", description: "Variantes y horarios de retiro.", price: 18_000, position: 1})
      variant(p, %{name: "Pequeña", price_delta: -3_000, position: 1})
      variant(p, %{name: "Mediana", is_default: true, position: 2})
      variant(p, %{name: "Grande", price_delta: 6_000, in_stock: false, position: 3})
      slot(p, %{day_label: "Vie 30 may", hours: "17:00–19:00", position: 1})
      slot(p, %{day_label: "Sáb 31 may", hours: "11:00–13:00", available: false, position: 2})
    end)
  end

  def price_boundaries do
    ensure("demo-prices", %{name: "Bordes de precio"}, fn s ->
      product(s, %{name: "Gratis", price: 0, position: 1})
      product(s, %{name: "Mínimo", price: 1, position: 2})
      product(s, %{name: "Miles", price: 18_000, position: 3})
      product(s, %{name: "Millones", price: 1_000_000, position: 4})
    end)
  end

  def all_statuses do
    ensure("demo-statuses", %{name: "Todos los estados"}, fn s ->
      ~w(available lowstock soldout oncommission hidden)
      |> Enum.with_index(1)
      |> Enum.each(fn {st, i} -> product(s, %{name: "Estado #{st}", price: 5_000, status: st, position: i}) end)
    end)
  end

  def invisible_mix do
    ensure("demo-invisible", %{name: "Visibles y ocultos"}, fn s ->
      product(s, %{name: "Visible A", price: 5_000, position: 1, visible: true})
      product(s, %{name: "Oculto", price: 5_000, position: 2, visible: false})
      product(s, %{name: "Visible B", price: 5_000, position: 3, visible: true})
    end)
  end

  # --- inserts -----------------------------------------------------------

  defp ensure(slug, attrs, children_fun \\ fn _ -> :ok end) do
    case Repo.get_by(Store, slug: slug) do
      nil ->
        store =
          %Store{}
          |> Store.changeset(Map.put(attrs, :slug, slug))
          |> Repo.insert!()

        children_fun.(store)
        store

      existing ->
        existing
    end
  end

  defp product(store, attrs) do
    %Product{}
    |> Product.changeset(Map.put(attrs, :store_id, store.id))
    |> Repo.insert!()
  end

  defp variant(product, attrs) do
    %ProductVariant{}
    |> ProductVariant.changeset(Map.put(attrs, :product_id, product.id))
    |> Repo.insert!()
  end

  defp slot(product, attrs) do
    %ProductPickupSlot{}
    |> ProductPickupSlot.changeset(Map.put(attrs, :product_id, product.id))
    |> Repo.insert!()
  end

  defp review(store, attrs) do
    {days_ago, attrs} = Map.pop(attrs, :days_ago, 1)

    placed_at =
      DateTime.utc_now() |> DateTime.add(-days_ago, :day) |> DateTime.truncate(:second)

    %Review{}
    |> Review.changeset(attrs |> Map.put(:store_id, store.id) |> Map.put(:placed_at, placed_at))
    |> Repo.insert!()
  end

  defp dec(s), do: Decimal.new(s)
end
