defmodule MyoningApi.Owner do
  @moduledoc """
  Write-side context for the authenticated owner. Creates/updates
  stores and products. Used by the admin/onboarding endpoints.
  """

  import Ecto.Query, warn: false
  alias MyoningApi.Repo
  alias MyoningApi.Storefront.{Store, Product}
  alias MyoningApi.Auth.Owner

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
    %Store{}
    |> Store.owner_changeset(attrs)
    |> Ecto.Changeset.put_change(:owner_id, owner.id)
    |> Repo.insert()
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
    attrs = Map.put(attrs, "store_id", store.id)

    %Product{}
    |> Product.changeset(attrs)
    |> Repo.insert()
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

  @doc "Update the owner's store settings."
  def update_store(%Store{} = store, attrs) do
    store
    |> Store.owner_changeset(attrs)
    |> Repo.update()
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
