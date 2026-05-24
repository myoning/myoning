defmodule MyoningApiWeb.OwnerStoreController do
  @moduledoc """
  POST /api/owner/stores         — create your first/next store.
  GET  /api/owner/stores         — list mine.
  POST /api/owner/stores/:id/products — add a product to your store.

  Auth: Bearer JWT (MyoningApiWeb.Plugs.Authenticate).
  Used by: Flutter onboarding (`AuthenticatedRepository.createStore`).
  Contract: API_CONTRACTS.md#post-owner-stores
  """
  use MyoningApiWeb, :controller

  alias MyoningApi.Owner

  def index(conn, _params) do
    stores = Owner.list_stores(conn.assigns.current_owner)
    json(conn, %{data: Enum.map(stores, &MyoningApiWeb.StoreJSON.show(%{store: &1}).data)})
  end

  def create(conn, params) do
    case Owner.create_store(conn.assigns.current_owner, params) do
      {:ok, store} ->
        conn
        |> put_status(:created)
        |> json(%{data: MyoningApiWeb.StoreJSON.show(%{store: store}).data})

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "invalid", details: changeset_errors(changeset)})
    end
  end

  @doc """
  GET /api/owner/stores/:store_id/products — products for a store
  the owner controls. 403 if the store belongs to someone else.
  """
  def products(conn, %{"store_id" => store_id}) do
    case MyoningApi.Owner.get_owned_store(conn.assigns.current_owner, store_id) do
      {:ok, store} ->
        products = MyoningApi.Owner.list_products(store)
        json(conn, MyoningApiWeb.StoreJSON.products(%{products: products}))

      {:error, :not_found} ->
        conn |> put_status(:not_found) |> json(%{error: "not_found"})

      {:error, :forbidden} ->
        conn |> put_status(:forbidden) |> json(%{error: "forbidden"})
    end
  end

  def create_product(conn, %{"store_id" => store_id} = params) do
    owner = conn.assigns.current_owner
    body = Map.drop(params, ["store_id"])

    with {:ok, store} <- Owner.get_owned_store(owner, store_id),
         {:ok, product} <- Owner.create_product(store, body) do
      conn
      |> put_status(:created)
      |> json(%{data: %{id: product.id, name: product.name, price: product.price}})
    else
      {:error, :not_found} ->
        conn |> put_status(:not_found) |> json(%{error: "not_found"})

      {:error, :forbidden} ->
        conn |> put_status(:forbidden) |> json(%{error: "forbidden"})

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "invalid", details: changeset_errors(changeset)})
    end
  end

  @doc "PATCH /api/owner/stores/:store_id/products/:id — edit a product."
  def update_product(conn, %{"store_id" => store_id, "id" => id} = params) do
    owner = conn.assigns.current_owner
    body = Map.drop(params, ["store_id", "id"])

    with {:ok, store} <- Owner.get_owned_store(owner, store_id),
         {:ok, product} <- Owner.update_product(store, id, body) do
      [payload] = MyoningApiWeb.StoreJSON.products(%{products: [product]}).data
      json(conn, %{data: payload})
    else
      {:error, :not_found} ->
        conn |> put_status(:not_found) |> json(%{error: "not_found"})

      {:error, :forbidden} ->
        conn |> put_status(:forbidden) |> json(%{error: "forbidden"})

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "invalid", details: changeset_errors(changeset)})
    end
  end

  @doc "DELETE /api/owner/stores/:store_id/products/:id"
  def delete_product(conn, %{"store_id" => store_id, "id" => id}) do
    owner = conn.assigns.current_owner

    with {:ok, store} <- Owner.get_owned_store(owner, store_id),
         {:ok, _product} <- Owner.delete_product(store, id) do
      send_resp(conn, 204, "")
    else
      {:error, :not_found} ->
        conn |> put_status(:not_found) |> json(%{error: "not_found"})

      {:error, :forbidden} ->
        conn |> put_status(:forbidden) |> json(%{error: "forbidden"})

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "invalid", details: changeset_errors(changeset)})
    end
  end

  @doc "PATCH /api/owner/stores/:store_id — edit store settings."
  def update_store(conn, %{"store_id" => store_id} = params) do
    owner = conn.assigns.current_owner
    body = Map.drop(params, ["store_id"])

    with {:ok, store} <- Owner.get_owned_store(owner, store_id),
         {:ok, updated} <- Owner.update_store(store, body) do
      json(conn, %{data: MyoningApiWeb.StoreJSON.show(%{store: updated}).data})
    else
      {:error, :not_found} ->
        conn |> put_status(:not_found) |> json(%{error: "not_found"})

      {:error, :forbidden} ->
        conn |> put_status(:forbidden) |> json(%{error: "forbidden"})

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "invalid", details: changeset_errors(changeset)})
    end
  end

  defp changeset_errors(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
  end
end
