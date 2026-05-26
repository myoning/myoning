defmodule MyoningApi.Storefront do
  @moduledoc """
  Read-side context for the public storefront. The buyer hits this through
  `/api/stores/:slug` and friends. No writes here yet — owner-side comes
  in a later sprint with auth.
  """

  import Ecto.Query, warn: false
  alias MyoningApi.Repo
  alias MyoningApi.Storefront.{Store, Product, Review}

  @doc """
  List the stores shown in the public directory (Vitrina). Paused stores are
  hidden; most active first, then alphabetical. Optional filters: `:query`
  (free text over name/description/city/category), `:category`, `:tag`.
  """
  def list_stores(opts \\ []) do
    Store
    |> where([s], s.is_paused == false)
    |> apply_query(opts[:query])
    |> apply_category(opts[:category])
    |> apply_tag(opts[:tag])
    |> order_by([s], desc: s.sales_count, asc: s.name)
    |> Repo.all()
  end

  @doc """
  First (lowest-position) real product photo per store, as a
  `%{store_id => image_url}` map. Used as a store's cover thumbnail in the
  Vitrina so cards show a real, relevant image instead of an emoji.
  """
  def cover_image_map(store_ids) when is_list(store_ids) do
    from(p in Product,
      where: p.store_id in ^store_ids and not is_nil(p.image_url) and p.image_url != "",
      order_by: [asc: p.position, asc: p.inserted_at],
      select: {p.store_id, p.image_url}
    )
    |> Repo.all()
    |> Enum.reduce(%{}, fn {sid, url}, acc -> Map.put_new(acc, sid, url) end)
  end

  @doc """
  Resolve a public slug: the live store, a store that *moved away* from this
  slug (still in its redirect window → show the "moved" page), or nothing.
  """
  def resolve_slug(slug) when is_binary(slug) do
    case get_store_by_slug(slug) do
      %Store{} = store -> {:active, store}
      nil -> moved_store(slug)
    end
  end

  def resolve_slug(_), do: :not_found

  defp moved_store(slug) do
    now = DateTime.utc_now()

    Store
    |> where([s], s.former_slug == ^slug and s.former_slug_until > ^now)
    |> Repo.one()
    |> case do
      %Store{} = store -> {:moving, store}
      nil -> :not_found
    end
  end

  defp apply_query(q, nil), do: q
  defp apply_query(q, ""), do: q

  defp apply_query(q, text) do
    like = "%#{String.replace(text, ~r/[%_]/, "")}%"

    where(
      q,
      [s],
      ilike(s.name, ^like) or ilike(s.description, ^like) or
        ilike(s.city, ^like) or ilike(s.category, ^like)
    )
  end

  defp apply_category(q, nil), do: q
  defp apply_category(q, ""), do: q
  defp apply_category(q, cat), do: where(q, [s], s.category == ^cat)

  defp apply_tag(q, nil), do: q
  defp apply_tag(q, ""), do: q
  defp apply_tag(q, tag), do: where(q, [s], ^tag in s.tags)

  @doc "Distinct non-empty store categories present in the directory (for chips)."
  def store_categories do
    Store
    |> where([s], s.is_paused == false and not is_nil(s.category))
    |> distinct(true)
    |> select([s], s.category)
    |> order_by([s], asc: s.category)
    |> Repo.all()
  end

  @doc """
  Load a single visible product (with variants + pickup slots) by store slug
  and product id. Returns `nil` if the slug, id, or product is not found.
  """
  def get_product_for_slug(slug, id) when is_binary(slug) and is_binary(id) do
    with {:ok, _uuid} <- Ecto.UUID.cast(id),
         %Store{} = store <- get_store_by_slug(slug) do
      Product
      |> where(store_id: ^store.id, id: ^id, visible: true)
      |> preload([:variants, :pickup_slots])
      |> Repo.one()
    else
      _ -> nil
    end
  end

  @doc """
  GET /api/stores/:slug — load a store by its public slug. Returns
  `nil` if no such slug exists or if it has been hard-paused (we keep
  paused stores visible with a banner; the controller decides what to
  show).
  """
  def get_store_by_slug(slug) when is_binary(slug) do
    Repo.get_by(Store, slug: slug)
  end

  @doc """
  GET /api/stores/:slug/products — visible products for a store, ordered
  by `position`, with variants and pickup slots preloaded.
  """
  def list_products_for_slug(slug) when is_binary(slug) do
    case get_store_by_slug(slug) do
      nil ->
        []

      store ->
        Product
        |> where(store_id: ^store.id, visible: true)
        |> order_by(asc: :position, asc: :inserted_at)
        |> preload([:variants, :pickup_slots])
        |> Repo.all()
    end
  end

  @doc """
  Public availability check for an owner picking a slug. Returns true
  when the slug is well-formed and not already taken.
  """
  def slug_available?(slug) when is_binary(slug) do
    if String.length(slug) in 2..64 and
         Regex.match?(~r/^[a-z0-9][a-z0-9-]*[a-z0-9]$/, slug) do
      not Repo.exists?(from s in Store, where: s.slug == ^slug)
    else
      false
    end
  end

  @doc """
  GET /api/stores/:slug/reviews — most recent first.
  """
  def list_reviews_for_slug(slug) when is_binary(slug) do
    case get_store_by_slug(slug) do
      nil ->
        []

      store ->
        Review
        |> where(store_id: ^store.id)
        |> order_by(desc: :placed_at)
        |> Repo.all()
    end
  end
end
