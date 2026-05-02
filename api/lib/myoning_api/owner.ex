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
    attrs =
      attrs
      |> Map.put("owner_id", owner.id)
      |> Map.put_new("whatsapp_phone", owner.phone_e164)

    %Store{}
    |> Store.changeset(attrs)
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
end
