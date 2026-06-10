defmodule MyoningApi.Sim.Reset do
  @moduledoc """
  Purges prior simulation data so a run is idempotent (`--reset`).

  Three kinds of sim data, removed in this order:

    1. **New sim stores** — any store whose slug is in the universe's set of NEW
       store slugs ∪ their `new_slug`s (the slug a `slug_moved` store renames to;
       after a prior run the store may live under that one, or be parked on its
       old slug mid-window). Deleting a store cascades its products/orders/
       reviews via `on_delete: :delete_all`.
    2. **Sim owners** — `Auth.Owner` rows whose phone matches our exact format
       (`+5698` + 7 digits). Removed after their stores so no FK dangles.
    3. **Sim activity on EXISTING (demo) stores** — orders and reviews whose
       `cart_token` starts with `sim-buyer-`. The store rows themselves are NOT
       sim-owned, so we delete only the sim rows and then RECOMPUTE each touched
       store's `rating`/`review_count` with the same context function the review
       path uses, so the denormalized figures stay correct.

  Everything runs in one transaction: a reset either fully lands or not at all.
  """

  import Ecto.Query

  alias MyoningApi.{Repo, Storefront}
  alias MyoningApi.Auth.Owner
  alias MyoningApi.Storefront.{Order, Review, Store}

  # Exact sim-owner phone shape: "+5698" then 7 digits. The LIKE is the cheap
  # filter; the regex is the precise gate so we never touch a real +5698 number
  # that wasn't minted by the builder.
  @owner_phone_like "+5698%"
  @owner_phone_rx ~r/^\+5698\d{7}$/

  @sim_token_like "sim-buyer-%"

  @doc """
  Purge prior sim data for this `universe_stores` list (normalized stores from
  the loader). Returns a counts map.
  """
  def purge(universe_stores) do
    {new_slugs, existing_slugs} = partition_slugs(universe_stores)

    Repo.transaction(fn ->
      stores_deleted = delete_new_stores(new_slugs)
      owners_deleted = delete_sim_owners()
      {orders_deleted, reviews_deleted, recomputed} = clean_existing(existing_slugs)

      %{
        stores_deleted: stores_deleted,
        owners_deleted: owners_deleted,
        existing_orders_deleted: orders_deleted,
        existing_reviews_deleted: reviews_deleted,
        existing_recomputed: recomputed
      }
    end)
    |> case do
      {:ok, counts} -> counts
    end
  end

  # NEW stores contribute their slug AND their new_slug (slug_moved target);
  # EXISTING stores contribute their slug to the "clean sim activity" set.
  defp partition_slugs(stores) do
    Enum.reduce(stores, {[], []}, fn store, {new_acc, existing_acc} ->
      if store.existing do
        {new_acc, [store.slug | existing_acc]}
      else
        slugs = [store.slug | List.wrap(store.new_slug)] |> Enum.filter(&is_binary/1)
        {slugs ++ new_acc, existing_acc}
      end
    end)
    |> then(fn {n, e} -> {Enum.uniq(n), Enum.uniq(e)} end)
  end

  defp delete_new_stores([]), do: 0

  defp delete_new_stores(slugs) do
    {count, _} =
      Store
      |> where([s], s.slug in ^slugs)
      |> Repo.delete_all()

    count
  end

  defp delete_sim_owners do
    # Filter precisely in Elixir (Postgres LIKE can't express "exactly 7 digits"
    # portably), so only builder-minted owners are removed.
    ids =
      Owner
      |> where([o], like(o.phone_e164, ^@owner_phone_like))
      |> select([o], {o.id, o.phone_e164})
      |> Repo.all()
      |> Enum.filter(fn {_id, phone} -> Regex.match?(@owner_phone_rx, phone) end)
      |> Enum.map(&elem(&1, 0))

    if ids == [] do
      0
    else
      {count, _} = Owner |> where([o], o.id in ^ids) |> Repo.delete_all()
      count
    end
  end

  # On existing demo stores: drop only sim orders/reviews (token prefix), then
  # recompute each touched store's rating/review_count via the context.
  defp clean_existing([]), do: {0, 0, 0}

  defp clean_existing(existing_slugs) do
    stores =
      Store
      |> where([s], s.slug in ^existing_slugs)
      |> Repo.all()

    store_ids = Enum.map(stores, & &1.id)

    {orders_deleted, _} =
      Order
      |> where([o], o.store_id in ^store_ids and like(o.cart_token, ^@sim_token_like))
      |> Repo.delete_all()

    # Capture which stores actually had sim reviews BEFORE deleting, so we only
    # recompute those (recompute is cheap, but this keeps the count honest).
    touched_ids =
      Review
      |> where([r], r.store_id in ^store_ids and like(r.cart_token, ^@sim_token_like))
      |> select([r], r.store_id)
      |> distinct(true)
      |> Repo.all()

    {reviews_deleted, _} =
      Review
      |> where([r], r.store_id in ^store_ids and like(r.cart_token, ^@sim_token_like))
      |> Repo.delete_all()

    recomputed =
      stores
      |> Enum.filter(&(&1.id in touched_ids))
      |> Enum.map(fn store ->
        {:ok, _} = Storefront.recompute_store_rating(Repo, store)
        store.id
      end)
      |> length()

    {orders_deleted, reviews_deleted, recomputed}
  end
end
