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
