defmodule MyoningApi.Storefront do
  @moduledoc """
  Context for the public storefront. The buyer hits this through
  `/api/stores/:slug` and friends. Mostly read-side; the review cycle adds the
  two writes that belong to the storefront itself — a buyer creating a review
  (`create_review/3`) and the owner replying to one (`reply_review/3`), each of
  which keeps the store's denormalized `rating`/`review_count` in sync.
  """

  import Ecto.Query, warn: false
  alias Ecto.Multi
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

  @directory_cache_key {__MODULE__, :directory_snapshot}

  @doc """
  Directory stores with their cover image attached (the store's own photo,
  else its first product photo). This is what the public Vitrina renders.

  Briefly cached (`:directory_cache_ttl_ms`, 30s in prod, 0 = off in
  dev/test): the page is identical for every anonymous visitor and LiveView
  mounts twice per page load (dead + connected), so without a cache every
  visit costs two full-catalog scans — free DB load for an unauthenticated
  connection flood.
  """
  def directory_stores do
    ttl = Application.get_env(:myoning_api, :directory_cache_ttl_ms, 30_000)
    now = System.monotonic_time(:millisecond)

    case ttl > 0 && :persistent_term.get(@directory_cache_key, nil) do
      {ts, data} when now - ts < ttl ->
        data

      _ ->
        data = compute_directory_stores()
        if ttl > 0, do: :persistent_term.put(@directory_cache_key, {now, data})
        data
    end
  end

  defp compute_directory_stores do
    stores = list_stores()
    covers = cover_image_map(Enum.map(stores, & &1.id))

    Enum.map(stores, fn s ->
      cover = if is_binary(s.image_url) and s.image_url != "", do: s.image_url, else: covers[s.id]
      Map.put(s, :cover_image, cover)
    end)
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
  True when `slug` is held by any store — as its live slug OR parked as a
  `former_slug` still inside its moving window. A renamed store's old link
  keeps redirecting until the window ends, so nobody may claim it meanwhile
  (squatting it would hijack the redirect, and a later rename could leave two
  stores parked on the same former slug). The single source of truth for
  "is this slug occupied" — creation, renames and availability all use it.
  `except: store_id` excludes one store (a rename checking against itself).
  """
  def slug_taken?(slug, opts \\ []) when is_binary(slug) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    from(s in Store,
      where: s.slug == ^slug or (s.former_slug == ^slug and s.former_slug_until > ^now)
    )
    |> exclude_store(opts[:except])
    |> Repo.exists?()
  end

  defp exclude_store(query, nil), do: query
  defp exclude_store(query, store_id), do: where(query, [s], s.id != ^store_id)

  @doc """
  Public availability check for an owner picking a slug. True when the slug is
  well-formed, not reserved, and not occupied (live or parked).
  """
  def slug_available?(slug) when is_binary(slug) do
    Store.valid_slug?(slug) and not slug_taken?(slug)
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

  @doc "A store's reviews, newest first (owner admin)."
  def list_reviews_for_store(%Store{id: store_id}) do
    Review
    |> where(store_id: ^store_id)
    |> order_by(desc: :placed_at)
    |> Repo.all()
  end

  # ---- writes ----------------------------------------------------------

  @doc """
  Create a buyer review for `store`, keyed by their device `cart_token`.

  The buyer controls only `author_name`, `rating`, `text` (validated by
  `Review.public_changeset/2`); the server derives `author_initials`,
  `placed_at`, `store_id` and stamps the `cart_token`. Insert + the store's
  `rating`/`review_count` recompute run in ONE transaction so the
  denormalized header figures never drift from the reviews table.

  Anti-abuse: one review per `cart_token` per store. A second attempt returns
  `{:error, :already_reviewed}` (a missing/blank token is treated as not
  allowed — a review must carry a device token).

  Returns `{:ok, %{review: review, store: store}}`, `{:error, changeset}` on
  invalid input, or `{:error, :already_reviewed}`.
  """
  def create_review(%Store{} = store, attrs, cart_token) do
    cond do
      not is_binary(cart_token) or cart_token == "" ->
        {:error, :already_reviewed}

      reviewed_by?(store.id, cart_token) ->
        {:error, :already_reviewed}

      true ->
        changeset = Review.public_changeset(%Review{}, attrs)

        if changeset.valid? do
          insert_review(store, changeset, cart_token)
        else
          # Surface the validation errors on the form.
          {:error, %{changeset | action: :insert}}
        end
    end
  end

  defp insert_review(%Store{} = store, changeset, cart_token) do
    name = Ecto.Changeset.get_field(changeset, :author_name)

    review_changeset =
      changeset
      |> Ecto.Changeset.put_change(:store_id, store.id)
      |> Ecto.Changeset.put_change(:cart_token, cart_token)
      |> Ecto.Changeset.put_change(:author_initials, Review.initials(name))
      |> Ecto.Changeset.put_change(:placed_at, DateTime.utc_now() |> DateTime.truncate(:second))
      |> Ecto.Changeset.validate_required(~w(author_initials placed_at)a)

    Multi.new()
    |> Multi.insert(:review, review_changeset)
    |> Multi.run(:store, fn repo, _changes -> recompute_store_rating(repo, store) end)
    |> Repo.transaction()
    |> case do
      {:ok, %{review: review, store: store}} -> {:ok, %{review: review, store: store}}
      {:error, :review, changeset, _} -> {:error, changeset}
    end
  end

  @doc """
  Has the device identified by `cart_token` already reviewed this store? Used
  to gate the buyer's "write a review" button. A nil/blank token can't have
  reviewed (and won't be allowed to).
  """
  def reviewed_by?(_store_id, token) when not is_binary(token) or token == "", do: false

  def reviewed_by?(store_id, cart_token) do
    Review
    |> where(store_id: ^store_id, cart_token: ^cart_token)
    |> Repo.exists?()
  end

  @doc """
  Owner replies to a review (or clears the reply with `nil`/blank). The review
  must belong to `store` — otherwise `{:error, :forbidden}`. Replying doesn't
  touch the store's `rating`/`review_count`.

  Returns `{:ok, review}`, `{:error, :forbidden}`, or `{:error, :not_found}`.
  """
  def reply_review(%Store{id: store_id} = _store, review_id, reply) when is_binary(review_id) do
    case Repo.get(Review, review_id) do
      nil ->
        {:error, :not_found}

      %Review{store_id: ^store_id} = review ->
        review
        |> Review.changeset(%{reply: normalize_reply(reply)})
        |> Repo.update()

      %Review{} ->
        {:error, :forbidden}
    end
  end

  # Empty/whitespace-only reply clears it back to nil.
  defp normalize_reply(reply) when is_binary(reply) do
    case String.trim(reply) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp normalize_reply(_), do: nil

  @doc """
  Recompute a store's denormalized `rating` (average, 1 decimal, as Decimal)
  and `review_count` (exact count) straight from the reviews table, and
  persist them. The single source of truth for the aggregates — both the
  create path and any backfill use it, so the figures can't drift.

  Takes a repo so it composes inside an `Ecto.Multi`; defaults to `Repo`.
  Returns `{:ok, store}`.
  """
  def recompute_store_rating(repo \\ Repo, %Store{id: store_id} = store) do
    {count, avg} =
      Review
      |> where(store_id: ^store_id)
      |> select([r], {count(r.id), avg(r.rating)})
      |> repo.one()

    rating =
      case avg do
        nil -> Decimal.new(0)
        %Decimal{} = d -> Decimal.round(d, 1)
      end

    store
    |> Ecto.Changeset.change(rating: rating, review_count: count)
    |> repo.update()
  end
end
