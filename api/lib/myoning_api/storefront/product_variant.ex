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
end
