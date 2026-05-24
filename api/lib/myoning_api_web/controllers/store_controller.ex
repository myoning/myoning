defmodule MyoningApiWeb.StoreController do
  @moduledoc """
  GET /api/stores/:slug — public storefront read.

  Auth: none (public).
  Body: none.
  Response: StoreJSON.show(%{store: store}) | 404 {"error": "not_found"}
  Used by: myoning Flutter buyer (`HttpStoreRepository.getStore`).
  Contract: API_CONTRACTS.md#get-stores-slug
  """
  use MyoningApiWeb, :controller

  alias MyoningApi.Storefront

  action_fallback MyoningApiWeb.FallbackController

  def show(conn, %{"slug" => slug}) when is_binary(slug) do
    case Storefront.get_store_by_slug(slug) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "not_found", slug: slug})

      store ->
        render(conn, :show, store: store)
    end
  end

  def show(conn, _params), do: not_found(conn)

  @doc """
  GET /api/stores/:slug/products
  Auth: none. Returns visible products with variants and pickup slots.
  Used by: myoning Flutter buyer (`HttpStoreRepository.getProducts`).
  Contract: API_CONTRACTS.md#get-stores-slug-products
  """
  def products(conn, %{"slug" => slug}) when is_binary(slug) do
    products = Storefront.list_products_for_slug(slug)
    render(conn, :products, products: products)
  end

  def products(conn, _params), do: not_found(conn)

  @doc """
  GET /api/stores/:slug/reviews
  Auth: none. Most recent first.
  Used by: myoning Flutter buyer (`HttpStoreRepository.getReviews`).
  Contract: API_CONTRACTS.md#get-stores-slug-reviews
  """
  def reviews(conn, %{"slug" => slug}) when is_binary(slug) do
    reviews = Storefront.list_reviews_for_slug(slug)
    render(conn, :reviews, reviews: reviews)
  end

  def reviews(conn, _params), do: not_found(conn)

  @doc """
  GET /api/stores/:slug/available
  Auth: none.
  Body: none.
  Response: {"slug": "...", "available": true|false}
  Used by: Flutter onboarding step 1 inline validator.
  Contract: API_CONTRACTS.md#get-stores-slug-available
  """
  def slug_available(conn, %{"slug" => slug}) when is_binary(slug) do
    json(conn, %{slug: slug, available: Storefront.slug_available?(slug)})
  end

  def slug_available(conn, _params), do: not_found(conn)

  defp not_found(conn) do
    conn
    |> put_status(:not_found)
    |> json(%{error: "not_found"})
  end
end
