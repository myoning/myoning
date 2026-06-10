defmodule MyoningApi.Owner do
  @moduledoc """
  Write-side context for the authenticated owner. Creates/updates
  stores and products. Used by the admin/onboarding endpoints.
  """

  import Ecto.Query, warn: false
  alias MyoningApi.{Plans, Repo, Slug, Storefront}
  alias MyoningApi.Storefront.{Store, Product}
  alias MyoningApi.Auth.Owner

  @slug_quarantine_days 30

  @doc "Stores belonging to this owner."
  def list_stores(%Owner{id: owner_id}) do
    Store
    |> where(owner_id: ^owner_id)
    |> order_by(asc: :inserted_at)
    |> Repo.all()
  end

  @doc """
  Create a new store for the owner. Auto-derives whatsapp_phone from
  the owner's phone if not provided — that's the whole point of phone
  auth: the messages go to the same number you logged in with.
  """
  def create_store(%Owner{} = owner, attrs) do
    attrs = Map.put_new(attrs, "whatsapp_phone", owner.phone_e164)

    # owner_id is assigned here from the session, never cast from client input
    # (owner_changeset doesn't accept it), so it can't be spoofed.
    changeset =
      %Store{}
      |> Store.owner_changeset(attrs)
      |> Ecto.Changeset.put_change(:owner_id, owner.id)

    # A parked slug (someone's former_slug, still redirecting during its
    # 30-day moving window) has no DB unique constraint backing it, so
    # squatting must be rejected here: taking it would hijack the mover's
    # redirect. Live-slug collisions still hit the unique index as a backstop.
    slug = Ecto.Changeset.get_field(changeset, :slug)

    if changeset.valid? and is_binary(slug) and Storefront.slug_taken?(slug) do
      {:error,
       changeset
       |> Map.put(:action, :insert)
       |> Ecto.Changeset.add_error(:slug, "has already been taken")}
    else
      Repo.insert(changeset)
    end
  end

  @doc "Look up a store the owner can edit (404 if not theirs)."
  def get_owned_store(%Owner{id: owner_id}, store_id) do
    case Repo.get(Store, store_id) do
      %Store{owner_id: ^owner_id} = store -> {:ok, store}
      %Store{} -> {:error, :forbidden}
      nil -> {:error, :not_found}
    end
  end

  @doc "Add a product to the owner's store."
  def create_product(%Store{} = store, attrs) do
    if product_limit_reached?(store) do
      {:error, :plan_limit}
    else
      attrs = Map.put(attrs, "store_id", store.id)

      %Product{}
      |> Product.changeset(attrs)
      |> Repo.insert()
    end
  end

  defp product_limit_reached?(%Store{} = store) do
    case Plans.product_limit(store.tier) do
      :infinity -> false
      max -> Repo.aggregate(from(p in Product, where: p.store_id == ^store.id), :count) >= max
    end
  end

  @doc "Visible products for the owner's store."
  def list_products(%Store{} = store) do
    Product
    |> where(store_id: ^store.id)
    |> order_by(asc: :position, asc: :inserted_at)
    |> preload([:variants, :pickup_slots])
    |> Repo.all()
  end

  @doc "Update a product the owner controls (forbidden/not_found if not theirs)."
  def update_product(%Store{id: store_id}, product_id, attrs) do
    case Repo.get(Product, product_id) do
      %Product{store_id: ^store_id} = product ->
        product |> Product.changeset(attrs) |> Repo.update()

      %Product{} ->
        {:error, :forbidden}

      nil ->
        {:error, :not_found}
    end
  end

  @doc "Delete a product the owner controls."
  def delete_product(%Store{id: store_id}, product_id) do
    case Repo.get(Product, product_id) do
      %Product{store_id: ^store_id} = product ->
        Repo.delete(product)

      %Product{} ->
        {:error, :forbidden}

      nil ->
        {:error, :not_found}
    end
  end

  @doc """
  Update the owner's store settings. Renames are NOT accepted here: the public
  link must go through `change_slug/2` (the 30-day moving machine), so any
  slug in the payload is dropped rather than silently bypassing it.
  """
  def update_store(%Store{} = store, attrs) do
    store
    |> Store.owner_changeset(Map.drop(attrs, ["slug", :slug]))
    |> Repo.update()
  end

  @doc """
  Set a store's plan tier (privileged — never cast from owner input). Also syncs
  the monthly contact cap to the tier. In prod this is reached only through a
  paid flow; on staging, the free one-click upgrade calls it (gated by
  `Plans.free_upgrade_enabled?/0`).
  """
  def set_tier(%Store{} = store, tier) do
    if Plans.valid?(tier) do
      store
      |> Ecto.Changeset.change(tier: tier, leads_cap: Plans.leads_cap(tier))
      |> Repo.update()
    else
      {:error, :invalid_tier}
    end
  end

  @doc """
  Change a store's public slug.

    * Renaming sends the old slug into a 30-day "moving" window (reserved +
      redirecting), then it frees for reuse.
    * You can always bounce back to your slug that's still in its window.
    * A brand-new (third) slug is only allowed after 30 days without changes.

  Orders are unaffected — they reference the store id, not the slug. Returns
  `{:ok, store}` or `{:error, :unchanged | :invalid | :taken | :cooldown}`.
  """
  def change_slug(%Store{} = store, raw_slug) do
    new = Slug.slugify(raw_slug)
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    cond do
      new == store.slug -> {:error, :unchanged}
      not Store.valid_slug?(new) -> {:error, :invalid}
      bounce?(store, new, now) -> apply_slug(store, new, store.slug, now)
      Storefront.slug_taken?(new, except: store.id) -> {:error, :taken}
      not stable?(store, now) -> {:error, :cooldown}
      true -> apply_slug(store, new, store.slug, now)
    end
  end

  defp bounce?(%Store{former_slug: f, former_slug_until: u}, new, now),
    do: f == new and not is_nil(u) and DateTime.compare(u, now) == :gt

  defp stable?(%Store{slug_changed_at: nil}, _now), do: true

  defp stable?(%Store{slug_changed_at: at}, now),
    do: DateTime.diff(now, at, :second) >= @slug_quarantine_days * 86_400

  defp apply_slug(store, new_current, new_former, now) do
    until = DateTime.add(now, @slug_quarantine_days * 86_400, :second)

    store
    |> Ecto.Changeset.change(
      slug: new_current,
      former_slug: new_former,
      former_slug_until: until,
      slug_changed_at: now
    )
    |> Ecto.Changeset.unique_constraint(:slug)
    |> Repo.update()
    |> case do
      {:ok, updated} ->
        {:ok, updated}

      {:error, %Ecto.Changeset{errors: errors}} ->
        if Keyword.has_key?(errors, :slug), do: {:error, :taken}, else: {:error, :invalid}
    end
  end

  @doc """
  Aggregate the owner's home view in one go: owner identity + their
  stores with simple counts. Drives the admin dashboard so the client
  doesn't fan out to multiple endpoints on first load.
  """
  def me_dashboard(%Owner{} = owner) do
    stores = list_stores(owner)

    enriched =
      Enum.map(stores, fn store ->
        product_count =
          Repo.aggregate(
            from(p in Product, where: p.store_id == ^store.id and p.visible == true),
            :count
          )

        Map.put(store, :product_count, product_count)
      end)

    %{owner: owner, stores: enriched}
  end
end
