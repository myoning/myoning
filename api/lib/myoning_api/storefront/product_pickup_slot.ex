defmodule MyoningApi.Storefront.ProductPickupSlot do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "product_pickup_slots" do
    field :day_label, :string
    field :hours, :string
    field :available, :boolean, default: true
    field :position, :integer, default: 0

    belongs_to :product, MyoningApi.Storefront.Product

    timestamps(type: :utc_datetime)
  end

  @required ~w(product_id day_label hours)a
  @optional ~w(available position)a

  def changeset(slot, attrs) do
    slot
    |> cast(attrs, @required ++ @optional)
    |> validate_required(@required)
    |> assoc_constraint(:product)
  end

  @doc """
  Changeset for nested editing through `Product.changeset` (`cast_assoc`). No
  `product_id` is required — `cast_assoc` injects the parent association.
  """
  def nested_changeset(slot, attrs) do
    slot
    |> cast(attrs, ~w(day_label hours available position)a)
    |> validate_required([:day_label, :hours])
  end
end
