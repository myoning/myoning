defmodule MyoningApi.Storefront.ProductVariant do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "product_variants" do
    field :name, :string
    field :price_delta, :integer, default: 0
    field :is_default, :boolean, default: false
    field :in_stock, :boolean, default: true
    field :position, :integer, default: 0

    belongs_to :product, MyoningApi.Storefront.Product

    timestamps(type: :utc_datetime)
  end

  @required ~w(product_id name)a
  @optional ~w(price_delta is_default in_stock position)a

  def changeset(variant, attrs) do
    variant
    |> cast(attrs, @required ++ @optional)
    |> validate_required(@required)
    |> assoc_constraint(:product)
  end

  @doc """
  Changeset for nested editing through `Product.changeset` (`cast_assoc`). No
  `product_id` is required — `cast_assoc` injects the parent association. We
  ignore `is_default` for now (the buyer's default variant falls back to the
  first; there's no owner control to mark a default yet).
  """
  def nested_changeset(variant, attrs) do
    variant
    |> cast(attrs, ~w(name price_delta in_stock position)a)
    |> validate_required([:name])
  end
end
