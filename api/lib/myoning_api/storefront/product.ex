defmodule MyoningApi.Storefront.Product do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  @statuses ~w(available lowstock soldout oncommission hidden)

  schema "products" do
    field :name, :string
    field :description, :string
    field :price, :integer
    field :stock, :integer, default: 0
    field :status, :string, default: "available"
    field :image_url, :string
    field :gradient, {:array, :string}, default: []
    field :position, :integer, default: 0
    field :visible, :boolean, default: true

    belongs_to :store, MyoningApi.Storefront.Store
    has_many :variants, MyoningApi.Storefront.ProductVariant, preload_order: [asc: :position]
    has_many :pickup_slots, MyoningApi.Storefront.ProductPickupSlot, preload_order: [asc: :position]

    timestamps(type: :utc_datetime)
  end

  @required ~w(store_id name price)a
  @optional ~w(description stock status image_url gradient position visible)a

  def changeset(product, attrs) do
    product
    |> cast(attrs, @required ++ @optional)
    |> validate_required(@required)
    |> validate_inclusion(:status, @statuses)
    |> validate_number(:price, greater_than_or_equal_to: 0)
    |> validate_number(:stock, greater_than_or_equal_to: 0)
    |> MyoningApi.Storefront.SafeStyle.validate_image_url(:image_url)
    |> MyoningApi.Storefront.SafeStyle.validate_colors(:gradient)
    |> assoc_constraint(:store)
  end
end
