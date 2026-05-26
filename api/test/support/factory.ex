defmodule MyoningApi.Factory do
  @moduledoc """
  Plain-function factory for building real storefront rows in tests.

  No third-party lib, no mocking: every `insert_*` builds a row through the
  real changeset and persists it to the sandboxed test DB, so tests exercise
  the same validations production does. Defaults are the minimum valid shape;
  pass an `overrides` map (or keyword) to vary any field for edge cases.

  These are the building blocks. Named edge-case compositions live in
  `MyoningApi.Storefront.Scenarios` (shared with seeds), built on top of these.
  """

  alias MyoningApi.Repo

  alias MyoningApi.Auth.Owner

  alias MyoningApi.Storefront.{
    Store,
    Product,
    ProductVariant,
    ProductPickupSlot,
    Review
  }

  @doc "A unique positive integer, for collision-free slugs/names."
  def uniq, do: System.unique_integer([:positive])

  def insert_owner(overrides \\ %{}) do
    n = uniq()
    phone = "+569" <> String.pad_leading(Integer.to_string(rem(n, 100_000_000)), 8, "0")

    %Owner{}
    |> Owner.changeset(Map.merge(%{phone_e164: phone}, Map.new(overrides)))
    |> Repo.insert!()
  end

  def insert_store(overrides \\ %{}) do
    n = uniq()

    attrs =
      Map.merge(%{slug: "store-#{n}", name: "Tienda #{n}"}, Map.new(overrides))

    %Store{}
    |> Store.changeset(attrs)
    |> Repo.insert!()
  end

  def insert_product(%Store{id: store_id}, overrides \\ %{}) do
    n = uniq()

    attrs =
      %{name: "Producto #{n}", price: 10_000, store_id: store_id}
      |> Map.merge(Map.new(overrides))

    %Product{}
    |> Product.changeset(attrs)
    |> Repo.insert!()
  end

  def insert_variant(%Product{id: product_id}, overrides \\ %{}) do
    n = uniq()

    attrs =
      %{name: "Variante #{n}", product_id: product_id}
      |> Map.merge(Map.new(overrides))

    %ProductVariant{}
    |> ProductVariant.changeset(attrs)
    |> Repo.insert!()
  end

  def insert_pickup_slot(%Product{id: product_id}, overrides \\ %{}) do
    attrs =
      %{day_label: "Vie 30 may", hours: "17:00–19:00", product_id: product_id}
      |> Map.merge(Map.new(overrides))

    %ProductPickupSlot{}
    |> ProductPickupSlot.changeset(attrs)
    |> Repo.insert!()
  end

  def insert_review(%Store{id: store_id}, overrides \\ %{}) do
    attrs =
      %{
        author_name: "Camila Rojas",
        author_initials: "CR",
        rating: 5,
        text: "Excelente, recomendado.",
        placed_at: DateTime.utc_now() |> DateTime.truncate(:second),
        store_id: store_id
      }
      |> Map.merge(Map.new(overrides))

    %Review{}
    |> Review.changeset(attrs)
    |> Repo.insert!()
  end
end
